%{
  configs: [
    %{
      name: "default",
      files: %{
        included: ["lib/my_app/"],
        excluded: []
      },
      strict: true,
      checks: %{
        enabled: [
          {Credo.Check.Warning.ForbiddenModule,
           [
             modules: [
               {Phoenix.Controller, "Core modules must not depend on Phoenix. Put web code in MyAppWeb."},
               {Phoenix.LiveView, "Core modules must not depend on Phoenix. Put web code in MyAppWeb."},
               {Phoenix.Component, "Core modules must not depend on Phoenix. Put web code in MyAppWeb."},
               {MyAppWeb, "Core modules must not call into MyAppWeb. Dependencies point from web to core."},
               {MyAppWeb.Endpoint, "Core modules must not call into MyAppWeb. Dependencies point from web to core."},
               {MyAppWeb.Router, "Core modules must not call into MyAppWeb. Dependencies point from web to core."}
             ]
           ]}
        ]
      }
    }
  ]
}
