---
id: sec-safe-binary-to-term
title: Decode untrusted binaries only with binary_to_term and :safe
category: security
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [security, deserialization]
applies_to:
  - ":erlang.binary_to_term(...)"
  - "decode a cookie or token"
  - "term from a socket, cache or queue"
detect:
  credo: [Wieland.Credo.NoUnsafeBinaryToTerm]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Call `:erlang.binary_to_term/2` with `[:safe]` on any binary that crossed a trust boundary, then check the shape of the result; prefer `JSON` for data from outside.

## Why
Plain `binary_to_term/1` creates every atom the binary names, so crafted input can fill the atom table and crash the node. With `:safe`, a binary that would create a new atom fails with `ArgumentError` instead. The decoded term is still untrusted data: match its shape and never call a function that came out of it.

## Do
```elixir
defmodule Wieland.Examples.SecSafeBinaryToTerm do
  def decode_session(binary) when is_binary(binary) do
    case :erlang.binary_to_term(binary, [:safe]) do
      %{user_id: user_id} when is_integer(user_id) -> {:ok, user_id}
      _ -> {:error, :invalid_session}
    end
  rescue
    ArgumentError -> {:error, :invalid_session}
  end
end
```

## Don't
```elixir
def decode_session(cookie), do: :erlang.binary_to_term(cookie)
```
