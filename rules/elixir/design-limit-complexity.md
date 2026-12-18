---
id: design-limit-complexity
title: Split a function once its cyclomatic complexity passes 9
category: design
language: elixir
elixir_version: "1.20"
severity: warn
tier: 2
enforceability: check
tags: [design, readability, testing]
applies_to:
  - "long case with nested if"
  - "function with many branches"
  - "cond with many clauses"
detect:
  credo: [Credo.Check.Refactor.CyclomaticComplexity]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Keep each function's cyclomatic complexity at 9 or below; move branches into separate function clauses or replace them with a lookup map.

## Why
Every `if`, `case` clause, `cond` clause, `and` and `||` adds a path, and each path is a case to test and a place for a bug. Credo scores each function definition on its own, so splitting branches into clauses and helpers brings every part under the limit.

## Do
```elixir
defmodule Wieland.Examples.DesignLimitComplexity do
  @rates %{"standard" => 499, "express" => 1299, "overnight" => 2499}

  def shipping_cents("standard", subtotal) when subtotal >= 10_000, do: {:ok, 0}
  def shipping_cents(method, _subtotal), do: Map.fetch(@rates, method)
end
```

## Don't
```elixir
def shipping_cents(method, subtotal, country) do
  case method do
    "standard" ->
      if subtotal >= 10_000 or country == "US" and subtotal >= 5_000, do: {:ok, 0}, else: {:ok, 499}

    "express" ->
      if country == "US" || country == "CA", do: {:ok, 1299}, else: {:ok, 1999}

    "overnight" ->
      if country == "US", do: {:ok, 2499}, else: :error

    "pickup" ->
      {:ok, 0}

    _ ->
      :error
  end
end
```
