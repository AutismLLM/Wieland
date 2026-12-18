defmodule Adapters.Harness.Codex do
  def run(req), do: Adapters.Harness.Codex.Parser.parse(Adapters.Shared.Proc.run(req))
end
