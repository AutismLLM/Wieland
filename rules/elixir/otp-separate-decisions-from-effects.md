---
id: otp-separate-decisions-from-effects
title: Decide in pure functions, run effects in one thin process
category: otp
language: elixir
elixir_version: "1.20"
severity: deny
tier: 0
enforceability: judge
tags: [otp, design, testing]
applies_to:
  - "business logic inside handle_info"
  - "state machine in a GenServer"
  - "agent loop or workflow"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-18"
---

## Rule
Put the logic in a pure `decide(state, event)` that returns `{new_state, effects}`, with effects as plain data; one thin process calls it and performs the effects.

## Why
A pure `decide/2` is tested with plain data: no processes, mocks or sleeps. A recorded event list replays a bug exactly, and the effects can be logged or checked before anything runs. Logic tangled with HTTP calls in callbacks can only be tested by running the whole process.

## Do
```elixir
defmodule Wieland.Examples.OtpSeparateDecisionsFromEffects do
  use GenServer

  def decide(%{failures: 2} = state, {:failed, job}), do: {%{state | failures: 0}, [{:alert, job}]}
  def decide(%{failures: n} = state, {:failed, job}), do: {%{state | failures: n + 1}, [{:retry, job}]}
  def decide(state, _event), do: {state, []}

  @impl true
  def init(run_effect), do: {:ok, %{failures: 0, run_effect: run_effect}}

  @impl true
  def handle_info(event, state) do
    {state, effects} = decide(state, event)
    Enum.each(effects, state.run_effect)
    {:noreply, state}
  end
end
```

## Don't
```elixir
def handle_info({:failed, job}, state) do
  if state.failures >= 2 do
    :httpc.request(:post, {state.alert_url, [], ~c"text/plain", job}, [], [])
    {:noreply, %{state | failures: 0}}
  else
    Jobs.retry(job)
    {:noreply, %{state | failures: state.failures + 1}}
  end
end
```
