defmodule Wieland.Credo.NoUnsafeBinaryToTerm do
  use Credo.Check,
    id: "WL0001",
    base_priority: :high,
    category: :warning,
    explanations: [
      check: """
      `:erlang.binary_to_term/1` decodes any term, including new atoms and
      function references, from the bytes it is given. On untrusted input that
      is an atom-table DoS and a way to smuggle executable terms.

      Pass `[:safe]`, or use `Plug.Crypto.non_executable_binary_to_term/2`:

          :erlang.binary_to_term(bytes, [:safe])
      """
    ]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    Credo.Code.prewalk(source_file, &walk/2, ctx).issues
  end

  defp walk({:|>, _, [lhs, {{:., _, [:erlang, :binary_to_term]}, meta, args}]}, ctx) do
    {lhs, maybe_issue(ctx, meta, [:piped | args])}
  end

  defp walk({{:., _, [:erlang, :binary_to_term]}, meta, args} = ast, ctx) do
    {ast, maybe_issue(ctx, meta, args)}
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp maybe_issue(ctx, meta, [_bytes]), do: put_issue(ctx, issue_for(ctx, meta))

  defp maybe_issue(ctx, meta, [_bytes, opts]) do
    if is_list(opts) and :safe in opts do
      ctx
    else
      put_issue(ctx, issue_for(ctx, meta))
    end
  end

  defp maybe_issue(ctx, _meta, _args), do: ctx

  defp issue_for(ctx, meta) do
    format_issue(ctx,
      message: "Decode untrusted bytes with :erlang.binary_to_term(bytes, [:safe]).",
      trigger: ":erlang.binary_to_term",
      line_no: meta[:line]
    )
  end
end
