---
id: data-no-expensive-empty-check
title: Test for emptiness with a match or Enum.empty?, not a count
category: data
language: elixir
elixir_version: "1.20"
severity: warn
tier: 2
enforceability: check
tags: [data, performance]
applies_to:
  - "length(list) == 0"
  - "Enum.count(enum) > 0"
  - "is the list empty"
detect:
  credo: [Credo.Check.Warning.ExpensiveEmptyEnumCheck]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Check for an empty collection with a `[]` match, `list == []` or `Enum.empty?/1`, and for "any match" with `Enum.any?/2`; never compare `length/1` or `Enum.count` with 0 or 1.

## Why
`length/1` and `Enum.count` walk the whole collection to answer a question the first element settles. On a long list every check costs a full pass.

## Do
```elixir
defmodule Wieland.Examples.DataNoExpensiveEmptyCheck do
  def summary([]), do: "no items"
  def summary([_ | _] = items), do: "#{length(items)} items"

  def idle?(queue), do: Enum.empty?(queue)

  def any_overdue?(invoices), do: Enum.any?(invoices, & &1.overdue)
end
```

## Don't
```elixir
def summary(items) do
  if length(items) == 0, do: "no items", else: "#{length(items)} items"
end

def any_overdue?(invoices), do: Enum.count(invoices, & &1.overdue) > 0
```
