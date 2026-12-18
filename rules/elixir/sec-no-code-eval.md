---
id: sec-no-code-eval
title: Never evaluate code built from data
category: security
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [security, injection]
applies_to:
  - "Code.eval_string(...)"
  - "Code.eval_quoted(...)"
  - "Code.eval_file(...)"
  - "run a formula or expression from a user or an LLM"
detect:
  credo: [Wieland.Credo.NoCodeEval]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Application code never calls `Code.eval_string`, `Code.eval_quoted` or `Code.eval_file`; map the allowed operations to functions and look them up.

## Why
Evaluated code runs with every right the node has: it can call `System.cmd`, delete files and read secrets. Text from users and from LLMs is untrusted, and no sanitising of an expression string makes it safe to run.

## Do
```elixir
defmodule Wieland.Examples.SecNoCodeEval do
  @ops %{"add" => &Kernel.+/2, "sub" => &Kernel.-/2, "mul" => &Kernel.*/2}

  def apply_op(op, a, b) when is_number(a) and is_number(b) do
    case Map.fetch(@ops, op) do
      {:ok, fun} -> {:ok, fun.(a, b)}
      :error -> {:error, :unknown_op}
    end
  end
end
```

## Don't
```elixir
def calculate(expression) do
  {result, _binding} = Code.eval_string(expression)
  result
end
```
