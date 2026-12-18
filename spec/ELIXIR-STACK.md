# ELIXIR-STACK — the Elixir pack for Wieland (M11 plan)

Status: plan, 2026-12-18. Same engine, same words as the Rust, TypeScript and Go packs.

## 1. The idea

| Rust | TypeScript | Go | Elixir pack |
|---|---|---|---|
| `rules/*.md` | `rules/typescript/*.md` | `rules/go/*.md` | `rules/elixir/*.md`, ```` ```elixir ```` blocks |
| rustc | tsc + required flags | `go build` / type check in golangci-lint | `mix compile --warnings-as-errors` (compiler and type checker) |
| `detect.clippy` | `detect.oxlint`, `detect.tsconfig` | `detect.golangci` | `detect.credo` (check module names) |
| `deny-set/lints.toml` | `oxlintrc.json` | `golangci.yml` | `dist/elixir/deny-set/credo.exs` (allow-list) |
| `Cargo.toml` | `tsconfig.json` | `go.mod` | `mix.exs` (nearest manifest decides) |
| skill `wieland-rust` | `wieland-typescript` | `wieland-go` + `go-1-26-patch-notes` | `wieland-elixir` + `elixir-1-20-patch-notes` |
| `rust_edition` | `ts_version` | `go_version: "1.26"` | `elixir_version: "1.20"` |

Elixir needs a schema step the Go pack did not: `language` gains `elixir`, and `elixir_version` and
`detect.credo` are new fields (`spec/schema/rule.schema.yaml`). `categories-elixir.yaml` is the pack taxonomy.

## 2. Measured facts

| Fact | Value |
|---|---|
| Erlang/OTP on this box | 29.2 (erts-17.1.3), OpenSSL 3.0.2 on Ubuntu 22.04 |
| Elixir on this box | 1.20.5, compiled with OTP 29 (1.21.0-rc.0 exists; the pack targets 1.20) |
| Install | prebuilt from builds.hex.pm into `/opt/elixir-toolchain/{otp-29.2,elixir-1.20.5-otp-29}`, linked into `/usr/local/bin` (`erl`, `erlc`, `escript`, `elixir`, `elixirc`, `iex`, `mix`) |
| Hex, rebar3, Phoenix installer | Hex 2.8.0, rebar3, `phx_new` 1.8.19 |
| Detector | Credo 1.7.19 pinned in `tools/elixir/mix.exs`, built as the standalone escript `credo` (main module `WielandCredo.CLI`, which calls `Credo.CLI.main/1`), installed by `ci/install.sh` to `~/.wieland/tools/elixir/credo` |
| Config shape | `%{configs: [%{name: "default", files: %{included: ["lib/", "test/", "config/"]}, strict: true, checks: %{enabled: [{Mod, []}, ...]}}]}` runs only the listed checks; default style checks stayed silent |
| Output | `--format json --mute-exit-status`: `issues[]` with `check`, `filename`, `line_no`, `message`; a file path argument scopes the run to that file |
| Unknown check name | not an error: Credo prints `Ignoring an undefined check: X` to stderr and exits 0 |
| Locale | without a UTF-8 locale the VM warns about latin1 name encoding; the gate sets `ELIXIR_ERL_OPTIONS=+fnu` |
| Phoenix security scanner | Sobelow 0.20.0 (current on Hex), run as `mix sobelow` |

What a corpus Credo name must be: a module that exists in the pinned escript. `Credo.Check.Warning.UnusedProcessOperation`
appeared in a planning draft and does not exist; it was dropped. `Credo.Check.Warning.IExPry` exists and joins
`Dbg` and `IoInspect`.

## 3. Two blocking layers

1. **Compiler.** `mix compile --warnings-as-errors` in the project. Elixir 1.20's gradual type checker,
   undefined functions, unused variables and deprecations come back as warnings, and the flag makes them fail.
   Findings are reported as `[elixir compiler]` and belong to no rule. What the type checker does and does not
   catch is in `skills/elixir-1-20-patch-notes/SKILL.md`.
2. **Credo.** The pinned escript with `dist/elixir/deny-set/credo.exs`. Checks owned by a `gate` + `deny` rule
   block (22 checks), checks owned by a `check` rule print as advice (6), `judge` rules have no detector and live
   in the skill only. Three custom checks are compiled into the same escript:
   `Wieland.Credo.NoUnsafeBinaryToTerm`, `Wieland.Credo.NoCodeEval`, `Wieland.Credo.NoBareSpawn`.
   A fourth, `Wieland.Credo.ModuleBoundaries`, is project configuration rather than a corpus rule:
   `from`/`forbid`/`allow` rules on module prefixes (`Kernel.Runner` = the module and its
   submodules, `Kernel.Envelope*` = any name starting with the text) and `isolate` rules that keep
   sibling units (`Adapters.LLM.OpenAI` vs `Adapters.LLM.Anthropic`) apart. A project
   enables it with `.credo-boundaries.exs` + a `wieland.yaml` check
   (`templates/elixir-boundaries/`), which runs on the touched files via `$WIELAND_FILES`.

## 4. Decisions

- **E1 zero target-project pollution.** The target project gets no `credo` dependency, no config file and no
  new alias. The escript lives in `~/.wieland/tools/elixir`; the compiled config goes to the system temp
  directory. Sobelow is the exception and lives in a project template (`templates/elixir-phoenix/`), added by
  the owner of the project, not by the gate.
- **E2 allow-list config.** `credo.exs` names exactly the corpus checks, so Credo's default checks never run and
  an edit is judged only against rules the corpus states. `wieland check-detectors` compiles the config on an
  empty project and fails on any `Ignoring an undefined check` line on stderr, which is the detector existence
  check (Credo itself never fails on a typo).
- **E3 incremental compile on hooks.** The hook runs `mix compile --warnings-as-errors` without cleaning, so Mix
  recompiles only what changed, then Credo on the edited file. A compile that fails without any diagnostic is an
  infrastructure failure: it warns and exits 0, never blocks. `ELIXIR_ERL_OPTIONS=+fnu` is set unless the
  caller set it.
- **E4 custom AST checks.** Stock Credo has no check for `:erlang.binary_to_term/1` without `:safe`, for
  `Code.eval_*`, or for bare `spawn`. Three small checks in `tools/elixir/lib/wieland_credo/` cover them and are
  compiled into the same escript, so the pin is one artifact.
- **E5 honesty invariant.** `enforceability: gate` requires a non-empty `detect.credo` of checks that exist in the
  pin; tier 2 and 3 need a detector; `elixir_version` is required. The compiler layer is never counted as a
  rule and never claimed by one.
- **E6 examples compile-checked.** `wieland check-examples --pack elixir` compiles each ```` ```elixir ```` Do block
  with `elixirc --warnings-as-errors`, so a Do example that the 1.20 type checker warns about fails CI.

## 5. The 24-rule spike

13 gate, 5 check, 6 judge across eight of the ten categories in `categories-elixir.yaml`
(security `sec`, otp `otp`, errors `err`, types `type`, concurrency `conc`, config `cfg`, data `data`,
anti-patterns `anti`, design `design`, testing `test`; `conc` and `test` have no rule yet). Tiers 0 to 3 are all present.

| # | id | tier | enforceability | detector |
|---|---|---|---|---|
| 1 | `sec-no-code-eval` | 0 | gate, deny | Wieland.Credo.NoCodeEval |
| 2 | `sec-no-leaky-env` | 3 | gate, deny | Warning.LeakyEnvironment |
| 3 | `sec-no-unsafe-exec` | 0 | gate, deny | Warning.UnsafeExec |
| 4 | `sec-no-unsafe-to-atom` | 0 | gate, deny | Warning.UnsafeToAtom |
| 5 | `sec-safe-binary-to-term` | 0 | gate, deny | Wieland.Credo.NoUnsafeBinaryToTerm |
| 6 | `sec-validate-external-inputs` | 1 | judge | — |
| 7 | `otp-never-block-genserver` | 0 | judge | — |
| 8 | `otp-no-bare-spawn` | 0 | gate, deny | Wieland.Credo.NoBareSpawn |
| 9 | `otp-separate-decisions-from-effects` | 0 | judge | — |
| 10 | `otp-supervise-every-process` | 0 | judge | — |
| 11 | `err-no-raise-inside-rescue` | 3 | gate, deny | Warning.RaiseInsideRescue |
| 12 | `err-no-redundant-with-clause` | 2 | check | Refactor.RedundantWithClauseResult |
| 13 | `err-tagged-tuples-over-exceptions` | 0 | judge | — |
| 14 | `type-use-structs-at-boundaries` | 1 | judge | — |
| 15 | `cfg-no-compile-time-env` | 0 | gate, deny | Warning.ApplicationConfigInModuleAttribute |
| 16 | `cfg-no-mix-env-in-runtime` | 3 | gate, deny | Warning.MixEnv |
| 17 | `data-no-expensive-empty-check` | 2 | check | Warning.ExpensiveEmptyEnumCheck |
| 18 | `data-no-unsafe-map-get-pass` | 3 | gate, deny | Warning.MapGetUnsafePass |
| 19 | `data-no-unused-operation` | 3 | gate, deny | Warning.Unused{Enum,Map,List,String,Tuple,File,Path}Operation |
| 20 | `anti-no-constant-or-same-op` | 3 | gate, deny | Warning.OperationOnSameValues, Warning.OperationWithConstantResult |
| 21 | `anti-no-dbg-or-inspect` | 3 | gate, deny | Warning.Dbg, Warning.IoInspect, Warning.IExPry |
| 22 | `anti-no-unused-regex-or-keyword` | 2 | check | Warning.UnusedKeywordOperation, Warning.UnusedRegexOperation |
| 23 | `design-limit-complexity` | 2 | check | Refactor.CyclomaticComplexity |
| 24 | `design-limit-nesting` | 2 | check | Refactor.Nesting |

## 6. Tasks — M11

1. Record M11 (ROADMAP, TASKS, PLAN).
2. Schema and model: `language: elixir`, `elixir_version`, `detect.credo`, taxonomy, per-language gate honesty.
3. Pin Credo 1.7.19 in `tools/elixir/` and build the escript in `ci/install.sh` when `mix` is on `PATH`.
4. Custom checks `NoUnsafeBinaryToTerm`, `NoCodeEval`, `NoBareSpawn`.
5. Author the 24 rules; `validate rules/elixir` → 24 rules OK.
6. Compile: `dist/elixir/` (core, all, `wieland-elixir` skill, `credo.exs`, rulemap); drift gate covers it.
7. `check-detectors` for Elixir: compiled config on an empty project; an unknown check fails; CI self-test.
8. Gate Elixir path (`[elixir compiler]` then Credo) + `ci/fixtures/gate-elixir-{bad,good}`; hook on `.ex`/`.exs` walking to `mix.exs`.
9. `check-examples --pack elixir`; seeded broken block reported.
10. `templates/elixir-phoenix/`: Sobelow and boundary checks as project checks.
11. Ship `wieland-elixir` and `elixir-1-20-patch-notes`.
12. Close M11 (docs, both CI lanes green).

Each task's *Done when* is in `TASKS.md`.

**M11 exit:** a bad Elixir edit in a Mix project is blocked by `wieland hook` with a rule id and a fix line (a
compiler finding appears as `[elixir compiler]`); a good one passes; the Rust, TypeScript and Go packs are
unchanged and `compile --all --check` is clean.
