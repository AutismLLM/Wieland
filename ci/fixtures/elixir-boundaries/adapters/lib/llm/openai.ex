defmodule Adapters.LLM.OpenAI do
  @behaviour Adapters.LLM

  def stream(req), do: Adapters.Shared.SSE.stream(req)
  def fallback(req), do: Adapters.LLM.Anthropic.stream(req)
  def harness(req), do: Adapters.Harness.Codex.run(req)
end
