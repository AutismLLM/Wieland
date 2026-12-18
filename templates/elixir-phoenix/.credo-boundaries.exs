# Core modules (lib/my_app/) may not depend on Phoenix or the web layer. Rename MyApp/MyAppWeb.
# Rule syntax: see templates/elixir-boundaries/.credo-boundaries.exs.
%{
  configs: [
    %{
      name: "default",
      files: %{included: ["lib/"], excluded: [~r"/_build/", ~r"/deps/"]},
      strict: true,
      checks: %{
        enabled: [
          {Wieland.Credo.ModuleBoundaries,
           [
             rules: [
               [from: ["MyApp"], forbid: ["Phoenix", "MyAppWeb"]]
             ]
           ]}
        ]
      }
    }
  ]
}
