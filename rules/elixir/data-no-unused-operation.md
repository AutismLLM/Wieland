---
id: data-no-unused-operation
title: Use the result of every Enum, Map, List and String call
category: data
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [data, immutability, correctness]
applies_to:
  - "Map.put(...) on its own line"
  - "Enum.filter(...) result dropped"
  - "String.trim(...) result dropped"
  - "update a variable in place"
detect:
  credo:
    - Credo.Check.Warning.UnusedEnumOperation
    - Credo.Check.Warning.UnusedMapOperation
    - Credo.Check.Warning.UnusedListOperation
    - Credo.Check.Warning.UnusedStringOperation
    - Credo.Check.Warning.UnusedTupleOperation
    - Credo.Check.Warning.UnusedFileOperation
    - Credo.Check.Warning.UnusedPathOperation
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Bind, return or pipe the result of every call to `Enum`, `Map`, `List`, `String`, `Tuple`, `Path` and the query functions of `File`; a call whose result is dropped did nothing.

## Why
Elixir data is immutable: `Map.put(user, :role, :admin)` returns a new map and leaves `user` as it was. Models trained on mutable languages write the call on its own line and keep using the old value, so the update silently never happens.

## Do
```elixir
defmodule Wieland.Examples.DataNoUnusedOperation do
  def promote(user) do
    user
    |> Map.put(:role, :admin)
    |> Map.update(:tags, ["admin"], &["admin" | &1])
  end
end
```

## Don't
```elixir
def promote(user) do
  Map.put(user, :role, :admin)
  Map.update(user, :tags, ["admin"], &["admin" | &1])
  user
end
```

## Notes
`Enum.each/2` exists for side effects and is not flagged. `File` is checked only for functions that return a value and change nothing, such as `File.read/1`, `File.exists?/1` and `File.stat/1`.
