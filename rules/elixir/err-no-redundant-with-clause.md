---
id: err-no-redundant-with-clause
title: End a with chain on the last call instead of rewrapping its result
category: errors
language: elixir
elixir_version: "1.20"
severity: warn
tier: 2
enforceability: check
tags: [errors, with, readability]
applies_to:
  - "with ... {:ok, x} <- call() do {:ok, x} end"
  - "with chain of tagged tuples"
detect:
  credo: [Credo.Check.Refactor.RedundantWithClauseResult]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
When the last clause of a `with` matches `{:ok, x}` and the body only returns `{:ok, x}`, move that call into the body and return its result directly.

## Why
The extra clause adds a pattern and a variable that change nothing, and readers look for a transformation that is not there. The shorter chain returns the same success and the same errors.

## Do
```elixir
defmodule Wieland.Examples.ErrNoRedundantWithElse do
  def load_config(path) do
    with {:ok, body} <- File.read(path) do
      JSON.decode(body)
    end
  end
end
```

## Don't
```elixir
def load_config(path) do
  with {:ok, body} <- File.read(path),
       {:ok, config} <- JSON.decode(body) do
    {:ok, config}
  end
end
```

## Notes
The check skips any `with` that has an `else` block.
