defmodule GateElixirBad do
  defstruct [:name]

  @timeout Application.get_env(:gate_elixir_bad, :timeout)

  def timeout, do: @timeout

  def email(%GateElixirBad{} = user), do: user.email

  def atomize(input), do: String.to_atom(input)

  def run(command), do: :os.cmd(String.to_charlist(command))

  def decode(bytes), do: :erlang.binary_to_term(bytes)

  def evaluate(source), do: Code.eval_string(source)

  def fire, do: spawn(fn -> :ok end)

  def double(list) do
    Enum.map(list, &(&1 * 2))
    list
  end

  def env, do: Mix.env()

  def parse(text) do
    String.to_integer(text)
  rescue
    _ -> raise ArgumentError, "bad number"
  end

  def debug(value) do
    IO.inspect(value)
  end
end
