---
id: sec-no-unsafe-exec
title: Run external programs with an argument list, never a shell string
category: security
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [security, injection, processes]
applies_to:
  - ":os.cmd(...)"
  - ":erlang.open_port({:spawn, ...}, ...)"
  - "System.cmd(...)"
  - "shell out to a CLI tool"
detect:
  credo: [Credo.Check.Warning.UnsafeExec]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Start programs with `System.cmd/3`, or `:erlang.open_port/2` with `{:spawn_executable, path}` and `:args`; never `:os.cmd/1,2` or `{:spawn, command}`, which hand one string to a shell.

## Why
A shell parses the string, so a file name like `x; rm -rf ~` runs a second command. With an argument list each argument reaches the program unchanged and nothing parses it.

## Do
```elixir
defmodule Wieland.Examples.SecNoUnsafeExec do
  def thumbnail(input, output) do
    args = [input, "-resize", "200x200", output]

    case System.cmd("convert", args, env: [{"SECRET_KEY_BASE", nil}], stderr_to_stdout: true) do
      {_out, 0} -> :ok
      {out, status} -> {:error, {status, out}}
    end
  end
end
```

## Don't
```elixir
def thumbnail(input, output) do
  :os.cmd(~c"convert #{input} -resize 200x200 #{output}")
end
```
