---
id: otp-no-bare-spawn
title: Start background work under a supervisor, never with bare spawn
category: otp
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: gate
tags: [otp, processes, supervision]
applies_to:
  - "spawn(fn -> ... end)"
  - "spawn_link(...)"
  - "Process.spawn(...)"
  - "fire-and-forget work"
detect:
  credo: [Wieland.Credo.NoBareSpawn]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Start concurrent work with `Task.Supervisor.start_child/2` or `Task.Supervisor.async_nolink/2`, or as a child of a `DynamicSupervisor`; never with `spawn`, `spawn_link` or `Process.spawn`.

## Why
A bare process has no owner: nothing restarts it, shutdown does not wait for it, and no caller learns that it failed. `spawn_link` ties it to whatever process happened to start it. Models use `spawn` for fire-and-forget work because it is the shortest call.

## Do
```elixir
defmodule Wieland.Examples.OtpNoBareSpawn do
  @tasks Wieland.Examples.OtpNoBareSpawn.Tasks

  def children, do: [{Task.Supervisor, name: @tasks}]

  def send_receipt(email, deliver) when is_function(deliver, 1) do
    Task.Supervisor.start_child(@tasks, fn -> deliver.(email) end)
  end
end
```

## Don't
```elixir
def send_receipt(email, deliver) do
  spawn(fn -> deliver.(email) end)
end
```
