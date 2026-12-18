---
id: err-tagged-tuples-over-exceptions
title: Return {:ok, value} or {:error, reason} for expected failures
category: errors
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: judge
tags: [errors, api]
applies_to:
  - "raise for not found or invalid input"
  - "try/rescue for control flow"
  - "function that can fail"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
A function whose failure is a normal outcome (not found, invalid input, timeout) returns `{:ok, value}` or `{:error, reason}`; raise only for bugs, and give a raising variant a trailing `!`.

## Why
An exception hides failure from the return value, so callers forget the `rescue` or wrap everything in `try`. Tagged tuples chain through `with`, and a `case` on them names every outcome.

## Do
```elixir
defmodule Wieland.Examples.ErrTaggedTuplesOverExceptions do
  def parse_port(text) when is_binary(text) do
    case Integer.parse(text) do
      {port, ""} when port in 1..65_535 -> {:ok, port}
      _ -> {:error, {:invalid_port, text}}
    end
  end

  def parse_port!(text) do
    case parse_port(text) do
      {:ok, port} -> port
      {:error, reason} -> raise ArgumentError, inspect(reason)
    end
  end
end
```

## Don't
```elixir
def parse_port(text) do
  port = String.to_integer(text)
  if port in 1..65_535, do: port, else: raise("bad port")
end
```
