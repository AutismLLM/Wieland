defmodule Kernel.Envelope do
  alias Kernel.Store.Postgres

  def build(attrs), do: Ecto.Changeset.change(attrs)
  def agent(state), do: Kernel.Agent.cmd(state, :noop)
  def store, do: Postgres
end
