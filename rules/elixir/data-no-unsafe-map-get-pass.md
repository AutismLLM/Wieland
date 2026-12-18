---
id: data-no-unsafe-map-get-pass
title: Give Map.get a default before piping it into Enum
category: data
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [data, nil, correctness]
applies_to:
  - "|> Map.get(:key) |> Enum..."
  - "optional list field"
detect:
  credo: [Credo.Check.Warning.MapGetUnsafePass]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
When `Map.get` feeds an `Enum` function in a pipe, pass a default (`Map.get(map, key, [])`), or use `Map.fetch!/2` when the key must exist.

## Why
`Map.get/2` returns `nil` for a missing key, and every `Enum` function raises `Protocol.UndefinedError` on `nil`. The pipe works in tests with full data and crashes on the first record without the field.

## Do
```elixir
defmodule Wieland.Examples.DataNoUnsafeMapGetPass do
  def tag_names(post) do
    post
    |> Map.get(:tags, [])
    |> Enum.map(& &1.name)
  end
end
```

## Don't
```elixir
def tag_names(post) do
  post
  |> Map.get(:tags)
  |> Enum.map(& &1.name)
end
```
