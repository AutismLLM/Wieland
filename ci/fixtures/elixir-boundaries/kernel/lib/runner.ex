defmodule Kernel.Runner do
  alias Kernel.Store.{Memory, Postgres}

  def stores, do: [Memory, Postgres]
  def fetch(id), do: Kernel.Store.fetch(id)
end
