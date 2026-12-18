---
id: cfg-no-mix-env-in-runtime
title: Never call Mix.env in application code
category: config
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [config, releases]
applies_to:
  - "Mix.env()"
  - "if Mix.env() == :test"
  - "environment-specific behaviour"
detect:
  credo: [Credo.Check.Warning.MixEnv]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Functions under `lib/` never call `Mix.env/0`; put the per-environment value in `config/*.exs` and read it with `Application.get_env/3`.

## Why
Mix is a build tool and is not part of a release. Without it on the code path, `Mix.env()` fails with an undefined-function error, so code that ran in dev and test crashes in production.

## Do
```elixir
defmodule Wieland.Examples.CfgNoMixEnvInRuntime do
  def sandbox? do
    Application.get_env(:my_app, :sandbox, false)
  end
end
```

## Don't
```elixir
def sandbox?, do: Mix.env() == :test
```

## Notes
`config/test.exs` sets `config :my_app, sandbox: true`. The check skips `.exs` files, where `Mix.env/0` is expected.
