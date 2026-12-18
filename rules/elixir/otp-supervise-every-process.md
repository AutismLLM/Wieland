---
id: otp-supervise-every-process
title: Start every long-lived process from a supervision tree
category: otp
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: judge
tags: [otp, supervision, lifecycle]
applies_to:
  - "GenServer.start_link(...) outside a supervisor"
  - "Agent.start_link(...)"
  - "per-user or per-session process"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Every GenServer, Agent, Registry and Task.Supervisor is a child in the application's supervision tree; a process created on demand is started with `DynamicSupervisor.start_child/2`, never with `start_link` from a request or another worker.

## Why
A process started ad hoc is linked to whoever called `start_link`: it dies when that caller crashes, nothing restarts it, and the application cannot stop it in order on shutdown. No linter sees where `start_link` is called from, so this is judgement.

## Do
```elixir
defmodule Wieland.Examples.OtpSuperviseEveryProcess do
  use Application

  @sessions Wieland.Examples.OtpSuperviseEveryProcess.Sessions

  def start(_type, _args) do
    children = [{DynamicSupervisor, name: @sessions}]
    Supervisor.start_link(children, strategy: :one_for_one)
  end

  def start_session(child_spec), do: DynamicSupervisor.start_child(@sessions, child_spec)
end
```

## Don't
```elixir
def handle_login(user) do
  {:ok, pid} = GenServer.start_link(MyApp.Session, user)
  pid
end
```
