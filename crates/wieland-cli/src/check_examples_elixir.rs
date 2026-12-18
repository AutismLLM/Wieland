use std::path::Path;

use wieland_core::frontmatter::section_body;
use wieland_core::{Language, load_pack};

use crate::gate_elixir::parse_compiler_output;
use crate::tools;

const PROJECT_DIR: &str = "target/check-examples-elixir";

pub fn elixir_blocks(section: &str) -> Vec<String> {
    let mut blocks = Vec::new();
    let mut current: Option<Vec<&str>> = None;
    for line in section.lines() {
        match current.as_mut() {
            None => {
                if line.trim_start() == "```elixir" {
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
    let Some(corpus) = load_pack(rules_root, Language::Elixir).map_err(|e| e.to_string())? else {
        return Ok(true);
    };
    let project = Path::new(PROJECT_DIR);
    let out_dir = project.join("ebin");
    std::fs::create_dir_all(&out_dir)
        .map_err(|e| format!("creating {}: {e}", out_dir.display()))?;
    let mut total = 0;
    let mut broken = 0;
    for rule in &corpus.rules {
        let Some(section) = section_body(&rule.body, "Do") else {
            continue;
        };
        for (n, block) in elixir_blocks(&section).into_iter().enumerate() {
            total += 1;
            let file = project.join(format!("{}_{n}.ex", rule.id.replace('-', "_")));
            tools::write(&file, &format!("{block}\n"))?;
            let mut cmd = tools::tool_command("elixirc");
            if std::env::var_os("ELIXIR_ERL_OPTIONS").is_none() {
                cmd.env("ELIXIR_ERL_OPTIONS", "+fnu");
            }
            let output = cmd
                .arg("--warnings-as-errors")
                .arg("-o")
                .arg(&out_dir)
                .arg(&file)
                .output()
                .map_err(|e| format!("running elixirc: {e}"))?;
            let text = format!(
                "{}{}",
                String::from_utf8_lossy(&output.stdout),
                String::from_utf8_lossy(&output.stderr)
            );
            let diagnostics = parse_compiler_output(&text);
            for d in &diagnostics {
                eprintln!(
                    "check-examples: [{}] {}:{}: {}",
                    rule.id, d.file, d.line, d.message
                );
            }
            if !diagnostics.is_empty() {
                broken += 1;
            } else if !output.status.success() {
                eprintln!(
                    "check-examples: [{}] {}: elixirc failed: {}",
                    rule.id,
                    file.display(),
                    text.trim()
                );
                broken += 1;
            }
        }
    }
    println!(
        "check-examples: Elixir {} clean / {broken} broken ({total} Do block(s) from {} rule(s))",
        total - broken,
        corpus.len()
    );
    Ok(broken == 0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn extracts_elixir_blocks_only() {
        let section = "text\n```elixir\ndefmodule A do\nend\n```\n```go\npackage x\n```\n";
        assert_eq!(
            elixir_blocks(section),
            vec!["defmodule A do\nend".to_string()]
        );
    }
}
