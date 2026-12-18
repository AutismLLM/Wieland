defmodule Wieland.Credo.NoBareSpawn do
  use Credo.Check,
    id: "WL0003",
    base_priority: :high,
    category: :warning,
    explanations: [
      check: """
      A process started with bare `spawn/1,3` or `spawn_link/1,3` has no
      supervisor: nobody restarts it, nobody stops it on shutdown, and its
      crash is either lost or takes the caller down.

      Start work under a supervisor instead:

          Task.Supervisor.start_child(MyApp.TaskSupervisor, fn -> work() end)
      """
    ]

  @spawns [:spawn, :spawn_link]
  @owners [[:Kernel], [:Process]]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    Credo.Code.prewalk(source_file, &walk/2, ctx).issues
  end

  defp walk({op, meta, [_head | body]}, ctx) when op in [:def, :defp] do
    {{op, meta, [nil | body]}, ctx}
  end

  defp walk({:|>, _, [lhs, {name, meta, args}]}, ctx)
       when name in @spawns and is_list(args) and length(args) in [0, 2] do
    {lhs, report(ctx, meta, name)}
  end

  defp walk({name, meta, args} = ast, ctx)
       when name in @spawns and is_list(args) and length(args) in [1, 3] do
    {ast, report(ctx, meta, name)}
  end

  defp walk({{:., _, [{:__aliases__, _, owner}, name]}, meta, _args} = ast, ctx)
       when name in @spawns and owner in @owners do
    {ast, report(ctx, meta, name)}
  end

  defp walk({{:., _, [:erlang, name]}, meta, _args} = ast, ctx) when name in @spawns do
    {ast, report(ctx, meta, name)}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp report(ctx, meta, name) do
    issue =
      format_issue(ctx,
        message: "Start processes under a supervisor (Task.Supervisor, DynamicSupervisor), not bare #{name}.",
        trigger: "#{name}",
        line_no: meta[:line]
      )

    put_issue(ctx, issue)
  end
end
