---
id: anti-no-dbg-or-inspect
title: Remove dbg, IO.inspect and IEx.pry before committing
category: anti-patterns
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [anti-patterns, logging, debugging]
applies_to:
  - "dbg()"
  - "IO.inspect(...)"
  - "IEx.pry()"
  - "debug print"
detect:
  credo:
    - Credo.Check.Warning.Dbg
    - Credo.Check.Warning.IoInspect
    - Credo.Check.Warning.IExPry
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Committed code carries no `dbg`, `IO.inspect/1,2` or `IEx.pry`; log what you need with `Logger` at an explicit level.

## Why
Debug calls print to standard output on every call, in production too, skip log levels and metadata, and often dump whole structs, tokens and passwords included. Models add them while chasing a bug and leave them behind.

## Do
```elixir
defmodule Wieland.Examples.AntiNoDbgOrInspect do
  require Logger

  def charge(order_id, amount_cents) do
    Logger.debug("charging order", order_id: order_id, amount_cents: amount_cents)
    {:ok, {order_id, amount_cents}}
  end
end
```

## Don't
```elixir
def charge(order) do
  IO.inspect(order, label: "order")
  order |> dbg() |> do_charge()
end
```
