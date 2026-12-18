defmodule GateElixirGood do
  defstruct [:name]

  def timeout, do: Application.get_env(:gate_elixir_good, :timeout, 5_000)

  def name(%GateElixirGood{name: name}), do: name

  def atomize(input), do: String.to_existing_atom(input)

  def run(command, args) when is_binary(command) and is_list(args) do
    System.cmd(command, args, env: [{"PATH", "/usr/bin:/bin"}])
  end

  def decode(bytes), do: :erlang.binary_to_term(bytes, [:safe])

  def start(supervisor, work), do: Task.Supervisor.start_child(supervisor, work)

  def double(list), do: Enum.map(list, &(&1 * 2))

  def parse(text) do
    case Integer.parse(text) do
      {number, ""} -> {:ok, number}
      _ -> {:error, :not_a_number}
    end
  end
end
