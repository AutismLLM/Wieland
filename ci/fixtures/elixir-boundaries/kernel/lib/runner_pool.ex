defmodule Kernel.Runner.Pool do
  alias Kernel.Store, as: S
  alias Kernel.Store.{Memory}
  alias __MODULE__.Worker
  alias Kernel.Store
  alias Store.Postgres, as: PG

  def a, do: S.Postgres.query()
  def b, do: S.fetch()
  def c, do: Memory.get()
  def d, do: Worker.run()
  def e, do: PG.query()
end
