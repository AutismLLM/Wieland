---
id: otp-never-block-genserver
title: Keep slow I/O out of GenServer callbacks
category: otp
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: judge
tags: [otp, genserver, latency, llm]
applies_to:
  - "HTTP request inside handle_call"
  - "LLM or tool call inside a GenServer"
  - "GenServer.call timeout"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
`handle_call`, `handle_cast` and `handle_info` never wait on HTTP, LLM, tool or other slow I/O; run the work under a `Task.Supervisor`, return `{:noreply, state}` and answer with `GenServer.reply/2` when it finishes.

## Why
A GenServer handles one message at a time. While one callback waits on a model for 30 seconds, every other caller queues behind it, and `GenServer.call` gives up after 5 seconds by default. Models put the HTTP call straight into `handle_call` because it is the obvious place.

## Do
```elixir
defmodule Wieland.Examples.OtpNeverBlockGenserver do
  use GenServer

  @impl true
  def init(state), do: {:ok, state}

  @impl true
  def handle_call({:ask, prompt}, from, %{tasks: tasks, complete: complete} = state) do
    Task.Supervisor.start_child(tasks, fn -> GenServer.reply(from, complete.(prompt)) end)
    {:noreply, state}
  end
end
```

## Don't
```elixir
def handle_call({:ask, prompt}, _from, state) do
  request = {state.url, [], ~c"application/json", JSON.encode!(%{prompt: prompt})}
  {:ok, {_status, _headers, body}} = :httpc.request(:post, request, [], [])
  {:reply, body, state}
end
```

## Notes
The caller still waits for the answer, so give its `GenServer.call` a timeout that fits the work. If the task can fail, catch the failure and reply `{:error, reason}`; otherwise the caller hears nothing until its timeout.
