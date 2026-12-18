defmodule Wieland.Credo.ModuleBoundaries do
  use Credo.Check,
    id: "WL0004",
    base_priority: :high,
    category: :design,
    param_defaults: [rules: []],
    explanations: [
      check: """
      Enforces dependency boundaries between module namespaces.

      Each rule names the modules it applies to and the modules they may not
      reference. A prefix matches the module itself and every submodule
      (`Kernel.Runner` matches `Kernel.Runner` and `Kernel.Runner.Pool`); a trailing
      `*` matches any module whose name starts with the text (`Kernel.Envelope*`).

          rules: [
            [from: ["Kernel"], forbid: ["AppOne", "AppTwo", "Phoenix"]],
            [from: ["Kernel.Runner"], forbid: ["Kernel.Store.Postgres"]],
            [isolate: ["Adapters.LLM", "Adapters.Harness"],
             allow: ["Adapters.Shared"]]
          ]

      `isolate` makes every direct child of the listed namespaces a unit
      (`Adapters.LLM.OpenAI`) that may not reference any other unit of the
      same rule. `allow` exempts references in either kind of rule.
      References are aliases, imports, uses, requires and remote calls.
      """,
      params: [
        rules: "List of boundary rules: [from:, forbid:, allow:] or [isolate:, allow:]."
      ]
    ]

  @doc false
  @impl true
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    rules = Params.get(params, :rules, __MODULE__)
    ast = SourceFile.ast(source_file)
    visit(ast, nil, rules, ctx).issues
  end

  defp visit({:defmodule, _, [{:__aliases__, _, parts}, body]}, current, rules, ctx) do
    case module_name(parts) do
      nil -> visit(body, current, rules, ctx)
      name -> visit(body, nest(current, name), rules, ctx)
    end
  end

  defp visit({{:., _, [{:__aliases__, _, base}, :{}]}, meta, children}, current, rules, ctx)
       when is_list(children) do
    Enum.reduce(children, ctx, fn
      {:__aliases__, _, parts}, acc ->
        case {module_name(base), module_name(parts)} do
          {nil, _} -> acc
          {_, nil} -> acc
          {prefix, rest} -> check(prefix <> "." <> rest, meta, current, rules, acc)
        end

      _other, acc ->
        acc
    end)
  end

  defp visit({:__aliases__, meta, parts}, current, rules, ctx) do
    case module_name(parts) do
      nil -> ctx
      reference -> check(reference, meta, current, rules, ctx)
    end
  end

  defp visit({left, _meta, right}, current, rules, ctx) do
    ctx = visit(left, current, rules, ctx)
    visit(right, current, rules, ctx)
  end

  defp visit({left, right}, current, rules, ctx) do
    ctx = visit(left, current, rules, ctx)
    visit(right, current, rules, ctx)
  end

  defp visit(list, current, rules, ctx) when is_list(list) do
    Enum.reduce(list, ctx, fn item, acc -> visit(item, current, rules, acc) end)
  end

  defp visit(_leaf, _current, _rules, ctx), do: ctx

  defp module_name(parts) when is_list(parts) do
    if Enum.all?(parts, &is_atom/1) and parts != [] do
      Enum.map_join(parts, ".", &Atom.to_string/1)
    end
  end

  defp module_name(_parts), do: nil

  defp nest(nil, name), do: name
  defp nest(current, name), do: current <> "." <> name

  defp check(_reference, _meta, nil, _rules, ctx), do: ctx

  defp check(reference, meta, current, rules, ctx) do
    Enum.reduce(rules, ctx, fn rule, acc ->
      case violation(rule, current, reference) do
        nil -> acc
        message -> put_issue(acc, issue_for(acc, meta, reference, message))
      end
    end)
  end

  defp violation(rule, current, reference) do
    allow = Keyword.get(rule, :allow, [])

    cond do
      matches_any?(reference, allow) ->
        nil

      Keyword.has_key?(rule, :isolate) ->
        isolation_violation(Keyword.fetch!(rule, :isolate), current, reference)

      matches_any?(current, Keyword.get(rule, :from, [])) and
          matches_any?(reference, Keyword.get(rule, :forbid, [])) ->
        "#{current} must not reference #{reference} (forbidden: #{Enum.join(Keyword.get(rule, :forbid, []), ", ")})"

      true ->
        nil
    end
  end

  defp isolation_violation(groups, current, reference) do
    own = unit(current, groups)
    other = unit(reference, groups)

    if own != nil and other != nil and own != other do
      "#{own} must not reference the sibling #{other}; move shared code to an allowed module"
    end
  end

  defp unit(name, groups) do
    Enum.find_value(groups, fn group ->
      if String.starts_with?(name, group <> ".") do
        rest = String.replace_prefix(name, group <> ".", "")
        group <> "." <> hd(String.split(rest, "."))
      end
    end)
  end

  defp matches_any?(name, prefixes), do: Enum.any?(prefixes, &matches?(name, &1))

  defp matches?(name, prefix) do
    case String.split_at(prefix, -1) do
      {stem, "*"} -> String.starts_with?(name, stem)
      _ -> name == prefix or String.starts_with?(name, prefix <> ".")
    end
  end

  defp issue_for(ctx, meta, reference, message) do
    format_issue(ctx,
      message: message,
      trigger: reference,
      line_no: meta[:line]
    )
  end
end
