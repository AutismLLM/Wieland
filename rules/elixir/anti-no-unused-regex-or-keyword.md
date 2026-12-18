---
id: anti-no-unused-regex-or-keyword
title: Use the result of every Regex and Keyword call
category: anti-patterns
language: elixir
elixir_version: "1.20"
severity: warn
tier: 2
enforceability: check
tags: [anti-patterns, immutability, correctness]
applies_to:
  - "Keyword.delete(...) on its own line"
  - "Keyword.put_new(...) result dropped"
  - "Regex.replace(...) result dropped"
detect:
  credo:
    - Credo.Check.Warning.UnusedKeywordOperation
    - Credo.Check.Warning.UnusedRegexOperation
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Bind, return or pipe what `Regex` and `Keyword` functions return; `Keyword.delete(opts, :debug)` on its own line leaves `opts` unchanged.

## Why
These functions return new values and never change their arguments. A dropped result means the option was never removed or the text never replaced, and the code goes on with the old value.

## Do
```elixir
defmodule Wieland.Examples.AntiNoUnusedRegexOrKeyword do
  def start_opts(opts) do
    opts = Keyword.delete(opts, :debug)
    Keyword.put_new(opts, :timeout, 5_000)
  end

  def slug(title), do: Regex.replace(~r/[^a-z0-9]+/, String.downcase(title), "-")
end
```

## Don't
```elixir
def start_opts(opts) do
  Keyword.delete(opts, :debug)
  Keyword.put_new(opts, :timeout, 5_000)
end

def slug(title) do
  Regex.replace(~r/[^a-z0-9]+/, title, "-")
  String.downcase(title)
end
```
