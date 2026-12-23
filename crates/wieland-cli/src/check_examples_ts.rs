use std::collections::{BTreeMap, BTreeSet};
use std::path::{Path, PathBuf};
use std::process::Command;

use wieland_core::frontmatter::section_body;
use wieland_core::{
    Corpus, Enforceability, Language, Module, Pack, load_pack, oxlint_rules, pack_of,
    tsconfig_flags,
};

use crate::gate_typescript::{oxlint_rule_name, parse_tsc_line};
use crate::tools;

const PROJECT_DIR: &str = "target/check-examples-ts";
const PIXI_TYPES: &str = "tools/pixi/node_modules";

pub struct TsExample {
    pub file: String,
    pub rule_id: String,
}

pub fn ts_blocks(section: &str) -> Vec<String> {
    let mut blocks = Vec::new();
    let mut current: Option<Vec<&str>> = None;
    for line in section.lines() {
        match current.as_mut() {
            None => {
                if line.trim_start() == "```ts" || line.trim_start() == "```typescript" {
                    current = Some(Vec::new());
                }
            }
            Some(lines) => {
                if line.trim_start() == "```" {
                    blocks.push(lines.join("\n"));
                    current = None;
                } else {
                    lines.push(line);
                }
            }
        }
    }
    blocks
}

pub fn run(rules_root: &Path) -> Result<bool, String> {
    let load = |pack: Pack| load_pack(rules_root, pack).map_err(|e| e.to_string());
    let Some(corpus) = load(Language::Typescript.into())? else {
        return Ok(true);
    };
    type_check(&corpus, &corpus, Path::new(PROJECT_DIR))
}

pub fn run_module(rules_root: &Path, module: Module) -> Result<bool, String> {
    let load = |pack: Pack| load_pack(rules_root, pack).map_err(|e| e.to_string());
    let (Some(base), Some(corpus)) = (load(module.language().into())?, load(module.into())?) else {
        return Ok(true);
    };
    let types = std::fs::canonicalize(PIXI_TYPES)
        .map_err(|_| format!("{PIXI_TYPES} is missing (run `npm ci` in tools/pixi)"))?;
    let project = PathBuf::from(format!("target/check-examples-{}", module.name()));
    std::fs::create_dir_all(&project)
        .map_err(|e| format!("creating {}: {e}", project.display()))?;
    let link = project.join("node_modules");
    if !link.exists() {
        std::os::unix::fs::symlink(&types, &link)
            .map_err(|e| format!("linking {}: {e}", link.display()))?;
    }
    let clean = type_check(&corpus, &base, &project)?;
    Ok(detectors_agree(&corpus, &project)? && clean)
}

fn detectors_agree(corpus: &Corpus, project: &Path) -> Result<bool, String> {
    let rules = oxlint_rules(corpus);
    let mut expected: BTreeMap<String, &str> = BTreeMap::new();
    let mut targets: Vec<String> = Vec::new();
    std::fs::create_dir_all(project.join("dont")).map_err(|e| e.to_string())?;
    for rule in &corpus.rules {
        let section = section_body(&rule.body, "Do").unwrap_or_default();
        targets.extend((0..ts_blocks(&section).len()).map(|n| block_file("examples", &rule.id, n)));
        if rule.enforceability == Enforceability::Judge {
            continue;
        }
        let section = section_body(&rule.body, "Don't").unwrap_or_default();
        for (n, block) in ts_blocks(&section).into_iter().enumerate() {
            let file = block_file("dont", &rule.id, n);
            tools::write(&project.join(&file), &format!("{block}\n"))?;
            expected.insert(file, &rule.id);
        }
    }
    targets.extend(expected.keys().cloned());
    let config = tools::oxlint_config(project, &rules)?;
    let config = std::fs::canonicalize(&config).map_err(|e| e.to_string())?;
    let output = tools::oxlint_command()?
        .args(["--type-aware", "-c"])
        .arg(&config)
        .args(["--format", "json"])
        .args(&targets)
        .current_dir(project)
        .output()
        .map_err(|e| format!("running oxlint: {e}"))?;
    let report: serde_json::Value = serde_json::from_slice(&output.stdout).map_err(|_| {
        format!(
            "oxlint did not print JSON: {}",
            String::from_utf8_lossy(&output.stdout).trim()
        )
    })?;
    let mut found: BTreeSet<(String, String)> = BTreeSet::new();
    for diagnostic in report["diagnostics"].as_array().into_iter().flatten() {
        let name = diagnostic["code"].as_str().and_then(oxlint_rule_name);
        let owner = rules.iter().find(|d| Some(&d.name) == name.as_ref());
        if let (Some(owner), Some(file)) = (owner, diagnostic["filename"].as_str()) {
            found.insert((file.to_string(), owner.rule_id.clone()));
        }
    }
    let mut wrong = 0;
    for (file, rule_id) in &expected {
        if !found.contains(&(file.clone(), rule_id.to_string())) {
            eprintln!("check-examples: [{rule_id}] its own detector misses the Don't block");
            wrong += 1;
        }
    }
    for (file, rule_id) in found
        .iter()
        .filter(|(file, _)| file.starts_with("examples/"))
    {
        eprintln!("check-examples: [{rule_id}] reports the Do block {file}");
        wrong += 1;
    }
    if wrong == 0 {
        println!(
            "check-examples: {} Don't block(s) reported by their own detector, no Do block reported",
            expected.len()
        );
    }
    Ok(wrong == 0)
}

fn block_file(dir: &str, rule_id: &str, n: usize) -> String {
    format!("{dir}/{}__{n}.ts", rule_id.replace('-', "_"))
}

fn type_check(corpus: &Corpus, base: &Corpus, project: &Path) -> Result<bool, String> {
    let tsc = tools::typescript_bin("tsc")?;
    let types_root = tools::tools_root()
        .ok_or("HOME is not set")?
        .join("typescript")
        .join("node_modules")
        .join("@types");
    let examples_dir = project.join("examples");
    std::fs::create_dir_all(&examples_dir)
        .map_err(|e| format!("creating {}: {e}", examples_dir.display()))?;

    let mut examples: Vec<TsExample> = Vec::new();
    for rule in &corpus.rules {
        let Some(section) = section_body(&rule.body, "Do") else {
            continue;
        };
        for (n, block) in ts_blocks(&section).into_iter().enumerate() {
            let file = block_file("examples", &rule.id, n);
            tools::write(&project.join(&file), &format!("{block}\n"))?;
            examples.push(TsExample {
                file,
                rule_id: rule.id.clone(),
            });
        }
    }

    let mut options: Vec<String> = vec![
        "\"target\": \"es2024\"".to_string(),
        "\"module\": \"esnext\"".to_string(),
        "\"moduleResolution\": \"bundler\"".to_string(),
        "\"lib\": [\"es2024\", \"dom\"]".to_string(),
        "\"types\": [\"node\"]".to_string(),
        format!("\"typeRoots\": [\"{}\"]", types_root.display()),
        "\"noEmit\": true".to_string(),
    ];
    if pack_of(corpus).module.is_some() {
        options.push("\"skipLibCheck\": true".to_string());
    }
    for flag in tsconfig_flags(base) {
        options.push(format!("\"{}\": true", flag.name));
    }
    let files: Vec<String> = examples.iter().map(|e| format!("\"{}\"", e.file)).collect();
    tools::write(
        &project.join("tsconfig.json"),
        &format!(
            "{{\n  \"compilerOptions\": {{\n    {}\n  }},\n  \"files\": [{}]\n}}\n",
            options.join(",\n    "),
            files.join(", ")
        ),
    )?;

    println!(
        "check-examples: {} {} Do block(s) from {} rule(s); running tsc...",
        examples.len(),
        pack_of(corpus).name(),
        corpus.len()
    );
    let output = Command::new(&tsc)
        .args(["-p", "tsconfig.json", "--pretty", "false"])
        .current_dir(project)
        .output()
        .map_err(|e| format!("running {}: {e}", tsc.display()))?;
    let stdout = String::from_utf8_lossy(&output.stdout);
    let by_file: BTreeMap<&str, &str> = examples
        .iter()
        .map(|e| (e.file.as_str(), e.rule_id.as_str()))
        .collect();
    let mut broken = 0;
    for line in stdout.lines() {
        let Some(error) = parse_tsc_line(line) else {
            continue;
        };
        let rule = by_file.get(error.file.as_str()).copied().unwrap_or("?");
        eprintln!(
            "check-examples: [{rule}] {}:{}: {} {}",
            error.file, error.line, error.code, error.message
        );
        broken += 1;
    }
    if broken == 0 && !output.status.success() {
        return Err(format!("tsc failed: {}", stdout.trim()));
    }
    if broken == 0 {
        println!(
            "check-examples: {} {} clean / 0 broken",
            pack_of(corpus).name(),
            examples.len()
        );
        Ok(true)
    } else {
        eprintln!(
            "check-examples: {} {broken} error(s)",
            pack_of(corpus).name()
        );
        Ok(false)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extracts_ts_blocks_only() {
        let section =
            "text\n```ts\nconst a = 1;\n```\n```json\n{}\n```\n```ts\nconst b = 2;\n```\n";
        assert_eq!(ts_blocks(section), vec!["const a = 1;", "const b = 2;"]);
    }
}
