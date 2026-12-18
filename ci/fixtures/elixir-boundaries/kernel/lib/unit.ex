defmodule Kernel.Unit do
  def start(spec), do: Kernel.Runner.start(spec)
  def store, do: Kernel.Store
end
