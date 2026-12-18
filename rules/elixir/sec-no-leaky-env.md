---
id: sec-no-leaky-env
title: Unset secrets in the environment of every child process
category: security
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [security, secrets, processes]
applies_to:
  - "System.cmd(...)"
  - ":erlang.open_port(...)"
  - "run git, ffmpeg or another CLI"
detect:
  credo: [Credo.Check.Warning.LeakyEnvironment]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Every `System.cmd/3` and `:erlang.open_port/2` call passes an `:env` option that sets the secrets the child must not see to `nil`.

## Why
A child process inherits the whole environment of the node: database URLs, API keys, signing secrets. Any tool that prints its environment, writes a crash report or is compromised hands them on. Setting a variable to `nil` in `:env` removes it for that child only.

## Do
```elixir
defmodule Wieland.Examples.SecNoLeakyEnv do
  @scrubbed [{"DATABASE_URL", nil}, {"SECRET_KEY_BASE", nil}, {"OPENAI_API_KEY", nil}]

  def recent_commits(repo) do
    System.cmd("git", ["-C", repo, "log", "--oneline", "-n", "20"], env: @scrubbed)
  end
end
```

## Don't
```elixir
def recent_commits(repo) do
  System.cmd("git", ["-C", repo, "log", "--oneline", "-n", "20"])
end
```

## Notes
The check sees only that `:env` is present, not that it covers every secret. Keep the list in one module attribute and reuse it.
