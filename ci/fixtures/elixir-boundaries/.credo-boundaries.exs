%{
  configs: [
    %{
      name: "default",
      files: %{included: ["**/*.{ex,exs}"], excluded: [~r"/_build/", ~r"/deps/"]},
      strict: true,
      checks: %{
        enabled: [
          {Wieland.Credo.ModuleBoundaries,
           [
             rules: [
               [from: ["Kernel"], forbid: ["AppOne", "AppTwo", "Phoenix"]],
               [
                 from: ["Kernel.Envelope*", "Kernel.Agent*"],
                 forbid: ["Ecto", "Postgrex", "Req", "Kernel.Store", "Kernel.Runner", "Kernel.Unit"]
               ],
               [from: ["Kernel.Unit*"], forbid: ["Ecto", "Postgrex", "Kernel.Runner"]],
               [from: ["Kernel.Runner*"], forbid: ["Kernel.Store.Postgres*"]],
               [isolate: ["Adapters.LLM", "Adapters.Harness"], allow: ["Adapters.Shared"]]
             ]
           ]}
        ]
      }
    }
  ]
}
