---
id: cfg-no-compile-time-env
title: Read application config at runtime, not in module attributes
category: config
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [config, releases]
applies_to:
  - "@attr Application.get_env(...)"
  - "@attr Application.fetch_env!(...)"
  - "config/runtime.exs"
detect:
  credo: [Credo.Check.Warning.ApplicationConfigInModuleAttribute]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Call `Application.fetch_env!/2` or `Application.get_env/3` inside the function that needs the value; use `Application.compile_env/3` only when the value must be fixed at compile time.

## Why
A module attribute is evaluated when the module compiles. A release built in CI carries CI's value, and `config/runtime.exs` or environment variables read at boot never reach it.

## Do
```elixir
defmodule Wieland.Examples.CfgNoCompileTimeEnv do
  def base_url do
    Application.fetch_env!(:my_app, :base_url)
  end
end
```

## Don't
```elixir
defmodule MyApp.Client do
  @base_url Application.get_env(:my_app, :base_url)

  def base_url, do: @base_url
end
```
