---
name: elixir-1-20-patch-notes
description: Reference for what changed in Elixir 1.18, 1.19 and 1.20 (1.20.0 shipped 2026-06-03) and Erlang/OTP 28 and 29 versus the older Elixir and OTP covered in training data. Load this before writing, reviewing or gating Elixir on a 1.20/OTP 29 toolchain — covers the gradual set-theoretic type checker (what it warns about, what it does not do, why `mix compile --warnings-as-errors` is the gate), the built-in `JSON` module, the stricter compiler and OTP 28 regex rules, the new defaults in Phoenix 1.8 (Bandit, Req), and the OTP 28/29 changes that touch Elixir apps (PCRE2, code path, map order, ssh/ssl defaults). Easy to get wrong from stale knowledge, e.g. pulling in Jason for plain JSON, putting `~r` in a struct default, writing `size(var)` without a pin, or treating type warnings as optional noise.
---

# Elixir 1.20 and OTP 29 — what's actually new

Elixir 1.18 shipped 2024-12-19, 1.19 on 2025-10-16 and 1.20.0 on 2026-06-03. The last patch when this was written is **1.20.5** (2026-10-29). A 1.21.0 release candidate exists (`v1.21.0-rc.0`, 2026-11-30); this pack targets 1.20. Erlang/OTP 28.0 shipped 2025-05-21 and OTP 29.0 in May 2026; this box runs OTP 29.2 (erts-17.1.3).

Elixir 1.20 requires OTP 27+ and is compatible with OTP 29. Elixir 1.19 officially supports OTP 28.1 and later.

Lines marked **[tested]** were run on Elixir 1.20.5 / OTP 29.2 on 2026-12-18. Everything else comes from the sources at the bottom; fetch them when exact wording matters. This is a working summary.

## The type checker is on, it infers everything, and it only warns

Since 1.18 the compiler has type-checked function calls using inferred types. Each release widened what it understands:

| Release | Added |
|---|---|
| 1.18 | Checks calls against inferred patterns and return types; unused private clauses; patterns that can never match; `elem/2` at an invalid index; `try` branches that never match; `cond` branches that always pass or fail; using the result of `raise/2` |
| 1.19 | Protocol dispatch (string interpolation against `String.Chars`, `for` generators against `Enumerable`); anonymous functions are inferred and checked; captures like `&String.to_integer/1` carry their types |
| 1.20 | Inference of every language construct: guards, whole function bodies, across clauses, across applications (your dependencies); occurrence typing in `case`, `cond` and `with`; atom and domain keys in maps; most of the `Map` module typed; redundant clauses and dead code flagged |

Every finding is a **warning**, not an error. A project that ignores warnings ignores the type checker. The gate for this is `mix compile --warnings-as-errors` (since 1.18 the `:warnings_as_errors` option in `elixirc_options` and `test_elixirc_options` is deprecated in favor of that flag; Phoenix 1.8's generated `precommit` alias already runs it). **[tested]** (alias in a generated `mix.exs`)

What the checker reports on 1.20.5. All **[tested]**; the headline is the first line of the warning:

- `incompatible types given to Map.fetch!/2:` after `is_binary(x)` in a guard, then `Map.fetch!(x, :k)`
- `incompatible types given to String.upcase/1:` for `String.upcase(1)`
- `incompatible types given to Kernel.+/2:` for `x + "a"` after `is_integer(x)`, and for `v + "s"` when `v` came from `{:ok, v} <- a`
- `incompatible types given on function call:` for `f = fn %{} -> :map end; f.("hello")` (types shown as `(map() -> dynamic(:map))`)
- `the following clause is redundant:` for a second `nil ->` clause in a `case` whose earlier clauses covered `nil` and `binary()`
- `the following pattern will never match:` for `{:ok, v} = {:error, 1}`
- `unknown key .foo in expression:` for `m.foo` in a clause guarded by `not is_map_key(m, :foo)`
- `expected a tuple with at least 4 elements in Kernel.elem/2:` for `elem(x, 3)` in a clause guarded by `tuple_size(x) == 2`
- The classic `variable "x" is unused` and `undefined function` diagnostics are unchanged and arrive alongside (the second is an error, not a warning)

Behavior to know, against what the release notes imply:

- The 1.20 changelog uses `def example(x) when tuple_size(x) < 3` followed by `elem(x, 3)` as an example of a flagged violation. On 1.20.5 that exact form produced no warning; the `tuple_size(x) == 2` form did. **[tested]** Do not rely on range guards to find index bugs.
- An open map stays open: `is_map_key(m, :foo)` then `m.bar` is not flagged. **[tested]**
- The checker uses `dynamic()` for values it cannot pin down. It reports only when the supplied type and the accepted type are disjoint (the type given to `/` as `dynamic(integer() or binary())` is fine, because it may be an integer). So it finds guaranteed failures ("verified bugs"), not possible ones.
- It is **not** a place to put types. The 1.20 release adds no annotations and no type signatures. Typed structs and signatures are the next milestones; recursive and parametric types are planned for 1.21 and 1.22. Do not invent a `@type`-driven checking story, and do not expect `@spec` to produce new warnings.
- False positives are possible. The release notes say the rate is extremely low; when one shows up in code you did not write, the fix is a clearer pattern or guard, not `dynamic()` tricks.
- Since 1.20.2 the compiler can print per-module type-checking time with `profile: :time`.

Structs at boundaries give the checker real shapes to work with: a function that matches `%Order{}` gets a precise argument type, a function that takes a bare map gets `map()`.

## Built-in `JSON` (1.18)

`JSON` is in the standard library, built on the JSON support added in OTP 27. Do not add `:jason` just to encode and decode.

```elixir
JSON.encode!(%{a: [1, nil, "x"]})        #=> "{\"a\":[1,null,\"x\"]}"
JSON.decode("{\"a\":1}")                 #=> {:ok, %{"a" => 1}}
JSON.decode("{bad")                      #=> {:error, {:invalid_byte, 1, 98}}
JSON.decode!("[1.5]")                    #=> [1.5]
JSON.encode_to_iodata!(%{a: 1})          # iodata, for writing to a socket or file
```

All **[tested]**. The function names are `encode!/1`, `encode_to_iodata!/1` (the encoders are bang-only), `decode/1,3` and `decode!/1,3`. There is no `JSON.encode/1` and no `JSON.encode_to_iodata/1`.

- Structs are not encodable by default. `JSON.encode!(%URI{})` raises `Protocol.UndefinedError`; derive the protocol and name the fields: `@derive {JSON.Encoder, only: [:id, :name]}` **[tested]** (`@derive JSON.Encoder` alone encodes every field and leaks new ones; the error text says to use it carefully). For a struct you do not own, `Protocol.derive(JSON.Encoder, Mod, only: [...])`.
- `JSON.Encoder` is implemented for all `Calendar` types (`JSON.encode!(~D[2026-01-01])` gives `"\"2026-01-01\""`). **[tested]**
- Rules follow RFC 8259 and ECMA 404. The deriving syntax is the same as Jason's, which keeps migrations small.
- `JSON.decode` raises on integers beyond float64 range since 1.20.5 (1.19.7 and 1.18.6 carry the same fix; CVE-2026-115274). Decode untrusted JSON with the current patch release.
- Phoenix 1.8's generated `mix.exs` still lists `{:jason, "~> 1.2"}`. **[tested]** Existing code and libraries keep using it; new plain encode/decode does not need it.

## Compiler and language changes that now bite

- **Regexes and OTP 28.** OTP 28 moved `re` to PCRE2, which changed how a compiled regex is represented. A regex literal in a struct default is now an error: `defstruct re: ~r/foo/` raises `ArgumentError: invalid default value for struct field re, Regex defines custom escaping rules ...`. **[tested]** Build the regex in a constructor function instead. A regex in a module attribute (`@attr ~r/a/`) compiles on 1.20.5 **[tested]**; 1.18.4 had warned that OTP 28 rejected it, and later patches made the compiler recompile such regexes. Structs may define `__escape__/1` to control how they are escaped into AST (1.19).
- **Bit-pattern sizes need the pin.** `<<x::size(n), _::binary>> = bin` with `n` bound earlier warns (`the variable "n" is accessed inside size(...) of a bitstring but it was defined outside of the match. You must precede it with the pin operator`); write `size(^n)`. **[tested]** Inside a function head the argument is not yet bound, so match the size in the body.
- **`unless`** is soft-deprecated since 1.18 (no warning is emitted; `mix format --migrate` rewrites it to a negated `if`). On 1.20.5 `unless` compiles silently. **[tested]** New code uses `if`.
- **`require SomeModule`** no longer expands to the module at compile time (it still returns the module at runtime), so `require(SomeMod).some_macro()` can break (1.20).
- **Raw carriage returns** (CR line endings) are no longer allowed in strings, comments and after `?` (1.20). 1.19 warned first.
- **Hard deprecations in 1.20:** `File.stream!(path, modes, lines_or_bytes)` (use `File.stream!(path, lines_or_bytes, modes)`), `Kernel.ParallelCompiler.async/1` (use `pmap/2`), `Logger.*_backend` functions (use handlers), `xref: [exclude: ...]` (use `elixirc_options: [no_warn_undefined: ...]`). Mix now requires `:elixirc_paths` to be a list of strings.
- **1.19 deprecations:** struct update syntax without a struct pattern, `on_undefined_variable: :warn`, `Logger` `:backends` configuration. `mix cmd` no longer expands shell syntax (`--shell` restores it).
- **Lazy module loading (1.19)** makes compilation up to 4x faster on large projects. Two patterns break: processes spawned during compilation that call modules of the same project (use `Kernel.ParallelCompiler.pmap/2` or `Code.ensure_compiled!/1`), and `@on_load` callbacks that call other project modules (set `@compile {:autoload, true}` in the called module).
- **`module_definition: :interpreted` (1.20)**, set under `elixirc_options` in `mix.exs`, can cut compile time on big projects. It does not change the `.beam` files. Downsides: less precise compile-time stacktraces, anonymous functions inside `defmodule` limited to 20 arguments.
- `MIX_OS_DEPS_COMPILE_PARTITION_COUNT` (1.19) compiles dependencies in parallel OS processes; it raises memory use, so cap it on shared machines.

## Standard library and tooling worth knowing

- 1.18: `Enum.sum_by/2`, `Enum.product_by/2` **[tested]**, `Registry.lock/3`, `PartitionSupervisor.resize!/2`, ExUnit `parameterize:` (a module runs once per parameter map; values arrive in the test `config`), `async: true, group: :name` test groups (modules in one group run serially), `mix format --migrate`.
- 1.19: `min/2` and `max/2` in guards, `Access.values/0`, `String.count/2`, `Regex.to_embed/2`, `mix test --name-pattern`, `mix xref graph --format json`, every ExUnit test process gets a label.
- 1.20: `Integer.ceil_div/2` **[tested]**, `Integer.popcount/1`, `List.first!/1` and `List.last!/1` **[tested]**, `Process.get_label/1`, `mix test --dry-run`, `mix source MODULE`, `mix format --no-compile`.
- 1.18 added a compile lock and listeners so an editor, `iex` and Phoenix can react to a `mix compile` in another shell instead of recompiling.

## Security fixes in the 1.20 patch line

Run the newest patch release. From the changelog: `Version` limits integer components to 14 decimal bytes (1.20.1, CVE-2026-49762); `List.to_string/1` and `List.to_charlist/1` no longer recurse on invalid charlists (1.20.4, CVE-2026-75758); `URI.parse` bounds port values (CVE-2026-109821), JSON decoding raises on integers beyond float64 range (CVE-2026-115274) and `deps.partition` configuration is validated (CVE-2026-97209), all in 1.20.5.

## Erlang/OTP 28 and 29, for Elixir code

OTP 28:

- `re` is PCRE2. Syntax is stricter (`\i`, `\B` and `\8` raise), `\p{...}` results can differ because the Unicode data was updated, and a compiled pattern from `re:compile/2` cannot be reused across nodes or OTP versions. Elixir's `Regex` follows (see the struct default above).
- Priority messages (EEP 76): a process creates `:erlang.alias([:priority])`; senders use `:erlang.send(alias, msg, [:priority])`. Priority messages jump ahead of ordinary ones in the queue. No Elixir wrapper exists in the sources checked, so it is called through `:erlang`.
- Strict (`<:-`) and zip (`&&`) generators are Erlang comprehension syntax; they do not change Elixir's `for`.
- `erlang:hibernate/0` is a lighter hibernation that keeps the call stack. TLS 1.3 data transfer has less overhead (the release notes expect a 15 to 25 percent speed-up with no code change).

OTP 29 (29.0 notes):

- The current working directory is now **last** in the code path. A `.beam` file in the working directory with the same name as one in OTP is no longer loaded. Code that relied on loading modules from `.` first changes behavior.
- All ways of iterating a map return elements in the same order (`maps:keys/1`, comprehensions, `maps:to_list/1`, iterators). Code that depended on OTP 28's inconsistent orders may behave differently.
- The `ssh` daemon no longer enables the shell, exec and SFTP subsystems by default; each must be switched on explicitly. The preferred key exchange in `ssl` and `ssh` is a hybrid of ML-KEM-768 and X25519, with automatic fallback.
- Erlang-side only, no effect on Elixir source: native records (experimental), multi-valued comprehensions, `is_integer/3`, new default compiler warnings for `catch`, `and`/`or`, exported variables and unifying constructors.

OTP 29.2 (the version installed here; erts-17.1.3), from the release notes:

- `ssh` rejects public-key blobs and signatures with trailing data, requires the announced algorithm to match the key type, and rejects `authorized_keys` and `known_hosts` lines with trailing base64 bytes. Marked a potential incompatibility.
- The `ssh` SFTP server with the `root` option now refuses paths that resolve through a symbolic link outside the root (CVE-2026-116963). Links pointing outside can no longer be followed; replace them with bind mounts or move the target inside.
- ML-DSA (`ssh-mldsa-44/65/87`, `crypto:generate_key/3` from a seed) needs OpenSSL 3.5 or later. This box has OpenSSL 3.0.2, so those are unavailable here; the algorithms are disabled by default in `ssh` anyway.
- Fixes with CVEs in `public_key` (name constraints, signature algorithm checks), `ssl` (bounded certificate chain building), `erts` (`inet_drv` TCP packet parsing, `decode_packet/3`, x86-64 JIT binary matching) and the compiler (destructive update pass disabled by default).
- `binary_to_integer/1` and `list_to_integer/1` raise `badarg` on an embedded `+` or `-`.

## Phoenix 1.8 defaults

- New apps use **Bandit** (`adapter: Bandit.PhoenixAdapter` in `config.exs`, `{:bandit, "~> 1.5"}` in `mix.exs`). `mix phx.new --adapter` accepts `cowboy` or `bandit`, default `bandit` (Phoenix docs). The adapter lines in the generated project were **[tested]**.
- New apps include **Req** (`{:req, "~> 0.5"}`) and generate an `AGENTS.md` that says Req is the preferred HTTP client and that `:httpoison`, `:tesla` and `:httpc` should be avoided. **[tested]**
- The generated `mix.exs` defines `precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]`. **[tested]**
- Neither `credo` nor `sobelow` is a default dependency. **[tested]**

## Running on this box

- Prebuilt Erlang/OTP 29.2 and Elixir 1.20.5 (compiled with OTP 29) sit in `/opt/elixir-toolchain`, linked into `/usr/local/bin`. Without a UTF-8 locale the VM warns about latin1 name encoding; set `LANG=C.UTF-8` or `ELIXIR_ERL_OPTIONS=+fnu` (the Wieland gate passes the second).

## Sources

- Elixir v1.20 released: now a gradually typed language — https://elixir-lang.org/blog/2026/06/03/elixir-v1-20-0-released/
- Elixir v1.19 released: enhanced type checking and up to 4x faster compilation for large projects — https://elixir-lang.org/blog/2025/10/16/elixir-v1-19-0-released/
- Elixir v1.18 released: type checking of calls, LSP listeners, built-in JSON, and more — https://elixir-lang.org/blog/2024/12/19/elixir-v1-18-0-released/
- Type inference of all constructs and the next 15 months — https://elixir-lang.org/blog/2026/01/09/type-inference-of-all-and-next-15/
- Elixir CHANGELOG.md, tags v1.20.5 and branch v1.18 — https://github.com/elixir-lang/elixir/blob/v1.20.5/CHANGELOG.md, https://github.com/elixir-lang/elixir/blob/v1.18/CHANGELOG.md
- Changelog for Elixir v1.19 — https://hexdocs.pm/elixir/1.19/changelog.html
- Erlang/OTP 28 Highlights — https://www.erlang.org/blog/highlights-otp-28/
- Erlang/OTP 29 Highlights — https://www.erlang.org/blog/highlights-otp-29/
- Erlang/OTP 29.0 release announcement — https://www.erlang.org/news/188
- Erlang/OTP 29.2 release notes — https://github.com/erlang/otp/releases/tag/OTP-29.2
- mix phx.new (Phoenix 1.8) — https://hexdocs.pm/phoenix/Mix.Tasks.Phx.New.html; the project generated by `phx_new` 1.8.19 on this machine
