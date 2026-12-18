---
id: anti-no-constant-or-same-op
title: Remove operations whose result never changes
category: anti-patterns
language: elixir
elixir_version: "1.20"
severity: deny
tier: 3
enforceability: gate
tags: [anti-patterns, correctness]
applies_to:
  - "x == x"
  - "x - x"
  - "x * 1"
  - "x * 0"
detect:
  credo:
    - Credo.Check.Warning.OperationOnSameValues
    - Credo.Check.Warning.OperationWithConstantResult
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Never compare or combine a value with itself (`x == x`, `x != x`, `x - x`, `x / x`) or multiply by `0` or `1`; the result is fixed, so the code is a typo or a debugging leftover.

## Why
The expression reads like logic but always gives the same answer. Usually one side was meant to be another variable, as in `old != old` for `old != new`, and the branch that depends on it is dead.

## Do
```elixir
defmodule Wieland.Examples.AntiNoConstantOrSameOp do
  def changed?(old, new), do: old != new

  def net(gross, discount), do: gross - discount
end
```

## Don't
```elixir
def changed?(old, _new), do: old != old

def net(gross, _discount), do: gross * 1
```
