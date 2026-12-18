defmodule WielandCredo.MixProject do
  use Mix.Project

  def project do
    [
      app: :wieland_credo,
      version: "0.1.0",
      elixir: "~> 1.20",
      deps: deps(),
      escript: [main_module: WielandCredo.CLI, name: "credo"]
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [{:credo, "== 1.7.19"}]
  end
end
