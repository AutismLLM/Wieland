---
id: sec-no-unsafe-to-atom
title: Never turn outside text into new atoms
category: security
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [security, atoms, input]
applies_to:
  - "String.to_atom(...)"
  - "List.to_atom(...)"
  - "Module.concat(...)"
  - "query param or JSON key to atom"
detect:
  credo: [Credo.Check.Warning.UnsafeToAtom]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Map outside text to atoms through an explicit lookup table or `String.to_existing_atom/1`; never call `String.to_atom/1`, `List.to_atom/1` or `Module.concat` on input.

## Why
Atoms are never garbage-collected and the atom table has a fixed size (1,048,576 by default). A client that sends enough distinct strings fills it, and the whole node crashes with a dump, not just the request. Models reach for `String.to_atom/1` to turn params and JSON keys into map keys.

## Do
```elixir
defmodule Wieland.Examples.SecNoUnsafeToAtom do
  @sorts %{"name" => :name, "date" => :date}

  def parse_sort(param) do
    case Map.fetch(@sorts, param) do
      {:ok, field} -> {:ok, field}
      :error -> {:error, :unknown_sort}
    end
  end
end
```

## Don't
```elixir
def parse_sort(param), do: String.to_atom(param)
```
