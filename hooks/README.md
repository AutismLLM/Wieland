# Wieland hooks: every agent, every edit

`wieland hook` gates the file an agent just wrote. It picks the language from the extension
(`.rs`, `.ts/.tsx/.mts/.cts`, `.go`, `.ex/.exs`), walks up to the project manifest (`Cargo.toml`,
`tsconfig.json`, `go.mod`, `mix.exs`), runs the same gate as `wieland gate`, keeps the findings for the edited
file and answers in the agent's own format. A git `pre-commit` hook is the backstop for anything
that edits code without a hook: other agents, editors, people.

| Agent | Config file | Event | Reply | Template |
|---|---|---|---|---|
| Claude Code | `~/.claude/settings.json` or `.claude/settings.json` | `PostToolUse` on `Edit\|Write\|MultiEdit` | stderr, exit 2 | `claude-code/settings.json` |
| Codex CLI | `~/.codex/hooks.json` or `.codex/hooks.json` | `PostToolUse` on `apply_patch\|Edit\|Write` | stderr, exit 2; paths read from the patch text | `codex/hooks.json` |
| Cursor | `~/.cursor/hooks.json` or `.cursor/hooks.json` | `postToolUse` | `{"additional_context": …}` on stdout | `cursor/hooks.json` |
| Gemini CLI | `~/.gemini/settings.json` or `.gemini/settings.json` | `AfterTool` on `write_file\|replace` | `hookSpecificOutput.additionalContext`; `{}` when quiet | `gemini/settings.json` |
| Pi | `~/.pi/agent/extensions/` or `.pi/extensions/`; an app embedding Pi with `noExtensions: true` registers the same handler as an `extensionFactories` entry | `tool_result` for `edit`/`write` | appended to the tool result, `isError` on a block | `pi/wieland.ts` |
| anything else | `.git/hooks/pre-commit` | commit | blocks the commit | `pre-commit` |

`wieland hook --agent <claude|codex|cursor|gemini|pi>` selects the reply format; `--path <file>`
gates a file without reading hook JSON (the Pi extension uses it). Input is read from
`tool_input.file_path`, `tool_input.path`, a JSON-string `tool_input` (Cursor), a top-level
`file_path` (Cursor `afterFileEdit`) or the `*** Add/Update File:` lines of an `apply_patch`
(Codex).

## Project checks

A project can add its own checks in a `wieland.yaml` at any directory above the edited file:

```yaml
checks:
  - name: ui
    run: node tools/ui-check.mjs
    extensions: [.ts, .css]
    paths: [src/]
```

The hook runs every check whose `extensions` and `paths` match the edited file (relative to the
directory holding `wieland.yaml`), once per edit, with `sh -c` in that directory. `WIELAND_FILES`
holds the edited (or staged) files that matched, relative to that directory and separated by
spaces; it is empty under `gate --all`, so `run: tool $WIELAND_FILES` checks the touched files on
edit and commit and the whole project in a full run. A non-zero exit
blocks the edit as `[project:<name>]` with the last 20 lines of output. `gate --all` runs every
check of the project; `gate --staged` runs the ones matching staged files.

## Library modules

For TypeScript the gate also reads the nearest `package.json`. When it lists PixiJS 8 or `@pixi/3d`, the rules in
`rules/typescript/pixi/` join in, on every edit and in every other run. Their findings start with `pixi-`.

## Per edit vs per commit

The hook judges the edited file and does work proportional to the edit; the whole-program type
check runs at commit.

| Language | Hook (each edit) | `gate --staged` / pre-commit, CI |
|---|---|---|
| TypeScript | oxlint `--type-aware --type-check` on the edited file: the corpus rules and the file's own type errors (`[tsc TSnnnn]`) | `tsc -p --noEmit --incremental`, cache in `~/.cache/wieland/tsbuildinfo/`, plus oxlint |
| Go | golangci-lint on the edited files' packages | the whole module (`./...`) |
| Rust | `cargo clippy` (incremental) | same |
| Elixir | `mix compile --warnings-as-errors` (incremental) + Credo on the file | same |

Every tool the hook starts runs in its own systemd scope (`build.slice`, `MemoryMax` 2G,
`MemorySwapMax=0`, `RuntimeMaxSec` 90; `WIELAND_HOOK_MEMORY`, `WIELAND_HOOK_TIMEOUT`), or under
`timeout -k 2` when not root under systemd. Hitting a cap stops every process the tool started and
the edit goes through ungated. What moves to commit: errors an edit causes in other files (a
changed signature, a removed export), which the hook only ever reported as advice.
Measured 2026-12-18: one edit to an 88 KB file in a ~1M-line Effect-TS monorepo took 3.4 s
(before: a full `tsc` that grew to 8.7 GB and ran 15+ minutes).

## Rules every adapter keeps

- Only findings in the edited file block. Project-level findings (a missing required compiler
  option) come back as advice and block in `wieland gate --all`, `pre-commit` and CI.
- The language of the file decides which manifest counts. A folder may hold several (`go.mod` beside
  `tsconfig.json`); each file is checked by its own language's tools, in every scope, and `gate --all` checks all of
  them.
- A file nobody checks is named on stderr as `not checked: …`: no manifest above it, or a tool that did not run. One
  language's broken tool does not hide the findings of the others.
- Infrastructure failures never block an edit: no corpus, missing pinned tools, a tool that did not
  start. The hook warns on stderr and exits 0.
- Nothing is written into the project. Compiled configs go to the system temp directory.
- Paths listed in `~/.wieland/skip` (or the file named by `WIELAND_SKIP`) are never gated, by the
  hook or by `gate --staged` / pre-commit (CI sets `WIELAND_SKIP=/dev/null`): one
  path per line, `#` comments, `~/` and a trailing `/**` allowed, matched on whole path
  components; an entry ending in `*` (e.g. `app/wt-*`) matches any name starting with that text. For repositories too big for a full type-check per edit that check themselves.

## Install

1. `bash ci/install.sh` puts `wieland` on `PATH`, the corpus in `~/.wieland/rules`, the pinned
   TypeScript and Go tools in `~/.wieland/tools`, and the skills in `~/.claude/skills`.
2. Merge the template for each agent you use into its config file (user level to cover every
   project, project level to share with a team).
3. For Pi, copy `pi/wieland.ts` into `~/.pi/agent/extensions/` and run `/reload`.
4. pre-commit, either per repository: `cp hooks/pre-commit .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit`,
   or once for every repository: `ci/install.sh` puts it in `~/.wieland/hooks/pre-commit`; call it
   from your global `core.hooksPath` dispatcher (`"$HOME/.wieland/hooks/pre-commit" || exit 1`).
   Per repository `git config wieland.precommit block|advise|off`; unset means `block` for
   repositories under `WIELAND_PRECOMMIT_ROOT` (default `~/projects`) and skip everywhere else,
   so temp repos made by test suites are never gated. The gate runs in its own systemd scope capped at 180 s and 4 GB
   (`WIELAND_PRECOMMIT_TIMEOUT`, `WIELAND_PRECOMMIT_MEMORY`; `timeout` where systemd is absent);
   hitting a cap stops every process in the scope and the commit goes through with a warning. It runs `wieland gate --staged --fail-open`: a tool that cannot run warns, appends to
   `~/.wieland/infra.log` and lets the commit through.
5. Codex holds back a new or changed hook in `~/.codex/hooks.json` until it is trusted: run
   `codex` once and choose "Trust all and continue". Until then the hook does not run, silently.

Every gate tool (`cargo`, `go`, `golangci-lint`, `tsc`, `oxlint`) gets `~/.cargo/bin`, `~/go/bin` and
`/usr/local/go/bin` added to its `PATH` when missing, so agents that start hooks with a bare
environment still gate.

## What was verified, and how

`ci/check.sh` feeds each adapter the payload its documentation describes (Claude Code, Codex
`apply_patch`, Cursor `postToolUse` with a string `tool_input`, Gemini `AfterTool`) and runs the Pi
extension against a stub `ExtensionAPI` (`pi/stub-test.ts`). Claude Code is also validated live.
Elixir (`.ex`/`.exs`, `mix.exs`) is validated in `ci/check.sh` through the Claude Code and Cursor
payloads: both layers (compiler and Credo) block `gate-elixir-bad` with exit 2. Pi is also validated live as an embedded harness (extension factory in the host app). The global
pre-commit is validated live (bad commit blocked, good commit passes, `advise`, unset, missing tool).
It started opt-out and was switched to opt-in the same day: it gated commits in a repository nobody
had listed and in test suites' temp repos, one waiting 12 minutes on a full `tsc`.
Codex 0.177.3 is validated live: once the hook was trusted in the TUI, an `apply_patch` adding
`.unwrap()` was blocked and Codex quoted the finding back. Cursor and Gemini
CLI are not used on this machine; their templates are covered by the payload replay only.

## Older files

`post-tool-use.sh` and `settings.json.sample` are the first Claude Code wiring (a shell wrapper
around `gate --changed`). `wieland hook` replaces both; they stay for reference.
