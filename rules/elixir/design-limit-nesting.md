---
id: design-limit-nesting
title: Keep nesting inside a function to two levels
category: design
language: elixir
elixir_version: "1.20"
severity: warn
tier: 2
enforceability: check
tags: [design, readability]
applies_to:
  - "case inside if inside fn"
  - "Enum.map inside Enum.flat_map"
  - "deeply nested function body"
detect:
  credo: [Credo.Check.Refactor.Nesting]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Nest `if`, `unless`, `case`, `cond`, `with`, `for` and `fn` at most two levels deep in one function; move the inner level into a named function, a multi-clause function or a `for` with filters.

## Why
Each level adds a condition the reader has to hold in mind, and the code that matters ends up far from the clause that guards it. Pattern matching in function heads and `for` filters usually flatten it to one level.

## Do
```elixir
defmodule Wieland.Examples.DesignLimitNesting do
  def active_emails(accounts) do
    for %{active: true, users: users} <- accounts,
        %{email: email} <- users,
        is_binary(email),
        do: String.downcase(email)
  end
end
```

## Don't
```elixir
def active_emails(accounts) do
  Enum.flat_map(accounts, fn account ->
    if account.active do
      Enum.map(account.users, fn user ->
        case user.email do
          nil -> nil
          email -> String.downcase(email)
        end
      end)
    else
      []
    end
  end)
end
```
