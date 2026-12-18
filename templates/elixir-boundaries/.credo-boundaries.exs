# Module boundaries for one Mix project, checked by Wieland.Credo.ModuleBoundaries (built into
# ~/.wieland/tools/elixir/credo; the project needs no Credo dependency).
#
# A rule is either
#   [from: [...], forbid: [...], allow: [...]]  modules matching `from` may not reference `forbid`
#   [isolate: [...], allow: [...]]               every direct child of each listed namespace is a unit
#                                                that may not reference another unit of the rule
# Matching: "Kernel.Runner" matches Kernel.Runner and every submodule (Kernel.Runner.Pool), but not
# Kernel.RunnerX; a trailing * matches any name starting with the text ("Kernel.Envelope*" also
# matches Kernel.EnvelopeCodec). `allow` exempts references from a rule.
# References: alias (including alias A.{B, C}), import, use, require, @behaviour and remote calls,
# inside nested defmodules too. Aliases are resolved: `alias A.B, as: X` then `X.C` is checked as
# A.B.C, and so are `alias A.B` + `B.C`, alias-of-alias and `__MODULE__.Sub`.
#
# Replace the example rules below with your own.
%{
  configs: [
    %{
      name: "default",
      files: %{included: ["lib/", "test/"], excluded: [~r"/_build/", ~r"/deps/"]},
      strict: true,
      checks: %{
        enabled: [
          {Wieland.Credo.ModuleBoundaries,
           [
             rules: [
               [from: ["MyLib"], forbid: ["MyApp", "Phoenix"]],
               [from: ["MyLib.Core*"], forbid: ["Ecto", "Req", "MyLib.Store"]],
               [isolate: ["MyLib.Adapters"], allow: ["MyLib.Adapters.Shared"]]
             ]
           ]}
        ]
      }
    }
  ]
}
