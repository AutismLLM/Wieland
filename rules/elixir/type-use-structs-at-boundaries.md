---
id: type-use-structs-at-boundaries
title: Turn outside maps into structs at the boundary
category: types
language: elixir
elixir_version: "1.20"
severity: warn
tier: 1
enforceability: judge
tags: [types, structs, input]
applies_to:
  - "params[\"field\"] deep in the code"
  - "decoded JSON passed around as a map"
  - "string-keyed map from an API"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Convert decoded JSON, request params and other outside maps into a struct with known fields where they enter the system; pass the struct, not the raw map, to the rest of the code.

## Why
A misspelled key in a raw map reads as `nil` and fails far from the typo. With a struct the compiler catches it: `%User{emial: e}` does not compile, and `user.emial` on a value matched as `%User{}` draws a type warning.

## Do
```elixir
defmodule Wieland.Examples.TypeUseStructsAtBoundaries do
  @enforce_keys [:id, :email]
  defstruct [:id, :email, plan: :free]

  def from_params(%{"id" => id, "email" => email} = params)
      when is_integer(id) and is_binary(email) do
    plan = if params["plan"] == "pro", do: :pro, else: :free
    {:ok, %__MODULE__{id: id, email: email, plan: plan}}
  end

  def from_params(_params), do: {:error, :invalid_user}
end
```

## Don't
```elixir
def welcome(params) do
  send_email(params["emial"], "Welcome, #{params["name"]}")
end
```
