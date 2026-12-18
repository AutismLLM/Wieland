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
      References are aliases, imports, uses, requires and remote calls. Aliases
      (`alias A.B`, `alias A.B, as: X`, `alias A.{B, C}`, `__MODULE__.Sub`) are
      resolved, so `alias Kernel.Store, as: S` then `S.Postgres` is checked as
      `Kernel.Store.Postgres`.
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
    visit(ast, %{module: nil, aliases: %{}}, rules, ctx).issues
  end

  defp visit({:defmodule, _, [{:__aliases__, _, parts}, body]}, scope, rules, ctx) do
    case module_name(parts) do
      nil ->
        visit(body, scope, rules, ctx)

      name ->
        inner = %{scope | module: nest(scope.module, name)}
        visit(body, %{inner | aliases: collect_aliases(body, inner)}, rules, ctx)
    end
  end

  defp visit({{:., _, [{:__aliases__, _, base}, :{}]}, meta, children}, scope, rules, ctx)
       when is_list(children) do
    Enum.reduce(children, ctx, fn
      {:__aliases__, _, parts}, acc ->
        case {resolve(base, scope), module_name(parts)} do
          {nil, _} -> acc
          {_, nil} -> acc
          {prefix, rest} -> check(prefix <> "." <> rest, meta, scope.module, rules, acc)
        end

      _other, acc ->
        acc
    end)
  end

  defp visit({:__aliases__, meta, parts}, scope, rules, ctx) do
    if bare_alias?(parts, scope) do
      ctx
    else
      case resolve(parts, scope) do
        nil -> ctx
        reference -> check(reference, meta, scope.module, rules, ctx)
      end
    end
  end

  defp visit({left, _meta, right}, scope, rules, ctx) do
    ctx = visit(left, scope, rules, ctx)
    visit(right, scope, rules, ctx)
  end

  defp visit({left, right}, scope, rules, ctx) do
    ctx = visit(left, scope, rules, ctx)
    visit(right, scope, rules, ctx)
  end

  defp visit(list, scope, rules, ctx) when is_list(list) do
    Enum.reduce(list, ctx, fn item, acc -> visit(item, scope, rules, acc) end)
  end

  defp visit(_leaf, _scope, _rules, ctx), do: ctx

  defp collect_aliases(body, scope) do
    {_, aliases} =
      Macro.prewalk(body, scope.aliases, fn
        {:defmodule, _, _}, acc ->
          {nil, acc}

        {:alias, _, [target | opts]} = node, acc ->
          {node, add_alias(target, List.first(opts, []), %{scope | aliases: acc}, acc)}

        node, acc ->
          {node, acc}
      end)

    aliases
  end

  defp add_alias({{:., _, [{:__aliases__, _, base}, :{}]}, _, children}, _opts, scope, acc)
       when is_list(children) do
    case resolve(base, scope) do
      nil ->
        acc

      prefix ->
        Enum.reduce(children, acc, fn
          {:__aliases__, _, parts}, inner ->
            case module_name(parts) do
              nil -> inner
              rest -> Map.put(inner, List.last(parts), prefix <> "." <> rest)
            end

          _other, inner ->
            inner
        end)
    end
  end

  defp add_alias({:__aliases__, _, parts}, opts, scope, acc) do
    case resolve(parts, scope) do
      nil ->
        acc

      target ->
        case alias_as(opts) do
          nil -> Map.put(acc, List.last(parts), target)
          short -> Map.put(acc, short, target)
        end
    end
  end

  defp add_alias(_target, _opts, _scope, acc), do: acc

  defp alias_as(opts) when is_list(opts) do
    case Keyword.get(opts, :as) do
      {:__aliases__, _, [short]} when is_atom(short) -> short
      _ -> nil
    end
  end

  defp alias_as(_opts), do: nil

  defp bare_alias?([short], scope) when is_atom(short), do: Map.has_key?(scope.aliases, short)
  defp bare_alias?(_parts, _scope), do: false

  defp resolve([{:__MODULE__, _, _} | rest], %{module: current}) when is_binary(current) do
    join(current, rest)
  end

  defp resolve([first | rest] = parts, %{aliases: aliases}) when is_atom(first) do
    case Map.fetch(aliases, first) do
      {:ok, target} -> join(target, rest)
      :error -> module_name(parts)
    end
  end

  defp resolve(_parts, _scope), do: nil

  defp join(target, []), do: target

  defp join(target, rest) do
    case module_name(rest) do
      nil -> nil
      name -> target <> "." <> name
    end
  end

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
