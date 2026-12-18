---
id: sec-validate-external-inputs
title: Keep untrusted text out of SQL, shells, paths and regexes; time-box every wait
category: security
language: elixir
elixir_version: "1.20"
severity: warn
tier: 1
enforceability: judge
tags: [security, input, timeouts, llm]
applies_to:
  - "user or LLM text in a file path"
  - "interpolation into SQL"
  - "Regex.compile! on input"
  - "GenServer.call or Task.await without a timeout"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Text from users, HTTP clients or LLMs never goes into an SQL string, a shell command, a file path or a regex without validation or escaping; every `GenServer.call`, `Task.await` and HTTP request has an explicit timeout that fits the work.

## Why
Each sink has its own language, and outside text that reaches it unchecked becomes code: an SQL injection, a `../../etc/passwd` read, or a pattern like `(a+)+$` that hits the regex match limit and raises `SystemLimitError`. LLM output is outside text too. A wait with no fitting bound lets one slow dependency hold a process, and everything queued behind it, as long as the dependency likes.

## Do
```elixir
defmodule Wieland.Examples.SecValidateExternalInputs do
  @upload_root "/srv/uploads"

  def upload_path(name) when is_binary(name) do
    case Path.safe_relative(name) do
      {:ok, relative} -> {:ok, Path.join(@upload_root, relative)}
      :error -> {:error, :unsafe_path}
    end
  end

  def mentions?(text, term), do: Regex.match?(~r/#{Regex.escape(term)}/i, text)

  def lookup(server, key), do: GenServer.call(server, {:lookup, key}, 2_000)

  def fetch(url) when is_list(url) do
    :httpc.request(:get, {url, []}, [timeout: 10_000, connect_timeout: 5_000], [])
  end
end
```

## Don't
```elixir
def download(name), do: File.read!(Path.join("/srv/uploads", name))

def mentions?(text, term), do: Regex.match?(Regex.compile!(term), text)

def lookup(server, key), do: GenServer.call(server, {:lookup, key}, :infinity)

def report(owner), do: Repo.query!("SELECT * FROM reports WHERE owner = '#{owner}'")
```

## Notes
With a database, pass values as query parameters (`$1` in raw SQL, `^value` in Ecto) instead of interpolating them.
