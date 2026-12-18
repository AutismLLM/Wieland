use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::process::Command;

use wieland_core::{Detector, Language, Level, credo_checks, credo_exs, load_pack};

use crate::gate::{Report, Scope, Violation, path_matches, scope_files};
use crate::tools;

pub const COMPILER_RULE: &str = "elixir compiler";

#[derive(Debug, PartialEq, Eq)]
pub struct Diagnostic {
    pub file: String,
    pub line: u64,
    pub message: String,
}

pub struct Credo {
    pub issues: Vec<serde_json::Value>,
    pub undefined_checks: Vec<String>,
}

pub fn is_elixir(path: &str) -> bool {
    path.ends_with(".ex") || path.ends_with(".exs")
}

fn elixir_command(program: impl AsRef<std::ffi::OsStr>) -> Command {
    let mut cmd = tools::tool_command(program);
    if std::env::var_os("ELIXIR_ERL_OPTIONS").is_none() {
        cmd.env("ELIXIR_ERL_OPTIONS", "+fnu");
    }
    cmd
}

pub fn parse_compiler_output(text: &str) -> Vec<Diagnostic> {
    let mut out = Vec::new();
    let mut message: Option<String> = None;
    for line in text.lines() {
        let trimmed = line.trim();
        if let Some(rest) = trimmed
            .strip_prefix("warning: ")
            .or_else(|| trimmed.strip_prefix("error: "))
        {
            message = Some(rest.trim().to_string());
            continue;
        }
        let Some(location) = trimmed.strip_prefix("└─ ") else {
            continue;
        };
        let Some(text) = message.take() else {
            continue;
        };
        let location = location.split(": ").next().unwrap_or(location);
        let mut parts = location.split(':');
        let file = parts.next().unwrap_or("").to_string();
        let line = parts.next().and_then(|n| n.parse().ok()).unwrap_or(0);
        if file.is_empty() {
            continue;
        }
        out.push(Diagnostic {
            file,
            line,
            message: text,
        });
    }
    out
}

pub fn run_mix_compile(project: &Path) -> Result<Vec<Diagnostic>, String> {
    let output = elixir_command("mix")
        .args(["compile", "--warnings-as-errors"])
        .current_dir(project)
        .output()
        .map_err(|e| format!("running mix: {e}"))?;
    let text = format!(
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    let diagnostics = parse_compiler_output(&text);
    if diagnostics.is_empty() && !output.status.success() {
        let tail: Vec<&str> = text.lines().rev().take(15).collect();
        let tail: Vec<&str> = tail.into_iter().rev().collect();
        return Err(format!(
            "mix compile failed without a diagnostic: {}",
            tail.join("\n")
        ));
    }
    Ok(diagnostics)
}

pub fn run_credo(project: &Path, checks: &[Detector], files: &[String]) -> Result<Credo, String> {
    let bin = tools::elixir_bin("credo")?;
    let dir = tools::scratch_dir("gate-elixir")?;
    let config = dir.join("credo.exs");
    tools::write(&config, &credo_exs(checks))?;
    let output = elixir_command(&bin)
        .args(files)
        .arg("--config-file")
        .arg(&config)
        .args(["--format", "json", "--mute-exit-status"])
        .current_dir(project)
        .output()
        .map_err(|e| format!("running {}: {e}", bin.display()))?;
    let stdout = String::from_utf8_lossy(&output.stdout);
    let stderr = String::from_utf8_lossy(&output.stderr);
    let start = stdout.find('{').unwrap_or(stdout.len());
    let report: serde_json::Value = serde_json::from_str(&stdout[start..]).map_err(|_| {
        format!(
            "credo did not print JSON (broken config or install): {}{}",
            stdout.trim(),
            stderr.trim()
        )
    })?;
    let issues = report
        .get("issues")
        .and_then(serde_json::Value::as_array)
        .cloned()
        .unwrap_or_default();
    let undefined_checks = stderr
        .lines()
        .filter_map(|l| l.split_once("Ignoring an undefined check: "))
        .map(|(_, name)| name.trim().to_string())
        .collect();
    Ok(Credo {
        issues,
        undefined_checks,
    })
}

fn credo_violation(
    issue: &serde_json::Value,
    by_name: &HashMap<&str, &Detector>,
) -> (Violation, Level) {
    let field = |key: &str| {
        issue
            .get(key)
            .and_then(serde_json::Value::as_str)
            .unwrap_or("")
            .to_string()
    };
    let check = field("check");
    let check = check.strip_prefix("Elixir.").unwrap_or(&check).to_string();
    let file = field("filename");
    let line = issue
        .get("line_no")
        .and_then(serde_json::Value::as_u64)
        .unwrap_or(0);
    let message = field("message");
    match by_name.get(check.as_str()) {
        Some(detector) => (
            Violation {
                file,
                line,
                rule_id: detector.rule_id.clone(),
                title: format!("{} ({check}: {message})", detector.title),
                statement: detector.statement.clone(),
            },
            detector.level,
        ),
        None => (
            Violation {
                file,
                line,
                rule_id: format!("credo {check}"),
                title: message,
                statement: String::new(),
            },
            Level::Error,
        ),
    }
}

pub fn check(rules_root: &Path, project: &Path, scope: &Scope) -> Result<Report, String> {
    let corpus = load_pack(rules_root, Language::Elixir)
        .map_err(|e| e.to_string())?
        .ok_or_else(|| format!("no Elixir rules under {}", rules_root.display()))?;
    let checks = credo_checks(&corpus);
    let files = scope_files(scope).map(|list| {
        list.into_iter()
            .filter(|f| is_elixir(f))
            .collect::<Vec<_>>()
    });
    let mut report = Report {
        checked: checks.len() + 1,
        ..Report::default()
    };
    if files.as_ref().is_some_and(Vec::is_empty) {
        return Ok(report);
    }
    for diagnostic in run_mix_compile(project)? {
        report.blocking.push(Violation {
            file: diagnostic.file,
            line: diagnostic.line,
            rule_id: COMPILER_RULE.to_string(),
            title: diagnostic.message,
            statement: String::new(),
        });
    }
    let targets: Vec<String> = files
        .clone()
        .unwrap_or_default()
        .into_iter()
        .map(|f| relative_to(project, &f))
        .collect();
    let credo = run_credo(project, &checks, &targets)?;
    let by_name: HashMap<&str, &Detector> = checks.iter().map(|d| (d.name.as_str(), d)).collect();
    for issue in &credo.issues {
        let (violation, level) = credo_violation(issue, &by_name);
        if let Some(list) = &files {
            if !list.iter().any(|f| path_matches(f, &violation.file)) {
                continue;
            }
        }
        match level {
            Level::Error => report.blocking.push(violation),
            Level::Warn => report.advice.push(violation),
        }
    }
    for list in [&mut report.blocking, &mut report.advice] {
        list.sort_by(|a, b| a.file.cmp(&b.file).then(a.line.cmp(&b.line)));
    }
    Ok(report)
}

fn relative_to(project: &Path, file: &str) -> String {
    let path = PathBuf::from(file);
    path.strip_prefix(project)
        .map(|p| p.to_string_lossy().into_owned())
        .unwrap_or_else(|_| file.to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_warnings_type_warnings_and_errors() {
        let text = "Compiling 2 files (.ex)\n    warning: variable \"x\" is unused (if the variable is not meant to be used, prefix it with an underscore)\n    │\n  4 │   def unused(x), do: 1\n    │              ~\n    │\n    └─ lib/bad.ex:4:14: L1.Bad.unused/1\n\n    warning: this guard will never succeed:\n\n        is_integer(x) and is_binary(x)\n\n    type warning found at:\n    │\n 11 │   def impossible(x) when is_integer(x) and is_binary(x), do: x\n    │\n    └─ lib/bad.ex:11: L1.Bad.impossible/1\n\n    error: undefined function nope/1 (expected L1.Bad to define such a function)\n    │\n    └─ lib/other.ex:2:17: L1.Bad.call/0\n";
        assert_eq!(
            parse_compiler_output(text),
            vec![
                Diagnostic {
                    file: "lib/bad.ex".into(),
                    line: 4,
                    message: "variable \"x\" is unused (if the variable is not meant to be used, prefix it with an underscore)".into(),
                },
                Diagnostic {
                    file: "lib/bad.ex".into(),
                    line: 11,
                    message: "this guard will never succeed:".into(),
                },
                Diagnostic {
                    file: "lib/other.ex".into(),
                    line: 2,
                    message: "undefined function nope/1 (expected L1.Bad to define such a function)".into(),
                },
            ]
        );
    }

    #[test]
    fn elixir_extensions() {
        assert!(is_elixir("lib/a.ex"));
        assert!(is_elixir("test/a_test.exs"));
        assert!(!is_elixir("lib/a.eex"));
    }
}
