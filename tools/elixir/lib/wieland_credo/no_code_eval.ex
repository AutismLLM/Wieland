defmodule Wieland.Credo.NoCodeEval do
  use Credo.Check,
    id: "WL0002",
    base_priority: :high,
    category: :warning,
    explanations: [
      check: """
      `Code.eval_string/3`, `Code.eval_quoted/3` and `Code.eval_file/2` run
      arbitrary code. Text from users, files or language models that reaches
      them is remote code execution.

      Parse the input into data and dispatch on it with pattern matching.
      """
    ]

  @eval [:eval_string, :eval_quoted, :eval_quoted_with_env, :eval_file]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    Credo.Code.prewalk(source_file, &walk/2, ctx).issues
  end

  defp walk({{:., _, [{:__aliases__, _, [:Code]}, name]}, meta, _args} = ast, ctx)
       when name in @eval do
    issue =
      format_issue(ctx,
        message: "Code.#{name} runs arbitrary code; parse the input into data instead.",
        trigger: "Code.#{name}",
        line_no: meta[:line]
      )

    {ast, put_issue(ctx, issue)}
  end

  defp walk(ast, ctx), do: {ast, ctx}
end
