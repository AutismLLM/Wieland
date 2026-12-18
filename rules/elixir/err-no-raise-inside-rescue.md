---
id: err-no-raise-inside-rescue
title: Reraise with the original stacktrace inside rescue
category: errors
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [errors, debugging]
applies_to:
  - "rescue e -> raise e"
  - "log and rethrow"
  - "wrap an exception"
detect:
  credo: [Credo.Check.Warning.RaiseInsideRescue]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Inside a `rescue` block, re-raise with `reraise e, __STACKTRACE__` (or `reraise NewError, attrs, __STACKTRACE__` to wrap); never call `raise` there.

## Why
`raise` starts a new stacktrace that points at the rescue clause. The frames that show where the failure happened are gone from the log and the error tracker, and the bug takes longer to find.

## Do
```elixir
defmodule Wieland.Examples.ErrNoRaiseInsideRescue do
  require Logger

  def load!(path) do
    path |> File.read!() |> JSON.decode!()
  rescue
    e in [File.Error, JSON.DecodeError] ->
      Logger.error("cannot load #{path}: #{Exception.message(e)}")
      reraise e, __STACKTRACE__
  end
end
```

## Don't
```elixir
def load!(path) do
  path |> File.read!() |> JSON.decode!()
rescue
  e ->
    Logger.error("cannot load #{path}")
    raise e
end
```
