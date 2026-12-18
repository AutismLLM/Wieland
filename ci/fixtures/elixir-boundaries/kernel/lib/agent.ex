defmodule Kernel.Agent do
  def cmd(state, _event), do: {state, []}
  def notify(topic), do: Phoenix.PubSub.broadcast(Kernel.PubSub, topic, :changed)

  defmodule State do
    alias Kernel.Runner

    def runner, do: Runner
  end
end
