defmodule Codat.QueryBuilder do
  @moduledoc """
  Builder for Codat's query filter language.

  ## Example

      import Codat.QueryBuilder

      query =
        where("status", :eq, "Open")
        |> and_where("amountDue", :gt, 0)
        |> and_where("customerRef.companyName", :contains, "Acme")
        |> to_query_string()
      # => "status=Open&&amountDue>0&&customerRef.companyName~Acme"
  """

  @type clause :: {String.t(), operator(), term()}
  @type operator :: :eq | :neq | :gt | :gte | :lt | :lte | :contains
  @type combinator :: :and | :or

  @opaque t :: %__MODULE__{clauses: [{combinator() | :first, clause()}]}

  defstruct clauses: []

  @operator_map %{eq: "=", neq: "!=", gt: ">", gte: ">=", lt: "<", lte: "<=", contains: "~"}

  @doc "Starts a query with the given equality filter."
  @spec where(String.t(), operator(), term()) :: t()
  def where(field, operator, value) do
    validate_operator!(operator)
    %__MODULE__{clauses: [{:first, {field, operator, value}}]}
  end

  @doc "Appends an AND clause."
  @spec and_where(t(), String.t(), operator(), term()) :: t()
  def and_where(%__MODULE__{} = query, field, operator, value) do
    validate_operator!(operator)
    append_clause(query, :and, field, operator, value)
  end

  @doc "Appends an OR clause."
  @spec or_where(t(), String.t(), operator(), term()) :: t()
  def or_where(%__MODULE__{} = query, field, operator, value) do
    validate_operator!(operator)
    append_clause(query, :or, field, operator, value)
  end

  @doc "Converts a query struct to the Codat query string format."
  @spec to_query_string(t()) :: String.t()
  def to_query_string(%__MODULE__{clauses: clauses}) do
    clauses
    |> Enum.reverse()
    |> Enum.map_join("", fn
      {:first, clause} -> encode_clause(clause)
      {:and, clause} -> "&&" <> encode_clause(clause)
      {:or, clause} -> "||" <> encode_clause(clause)
    end)
  end

  @doc "Converts a keyword list or map to a query string using equality filters."
  @spec from_map(keyword() | map()) :: String.t()
  def from_map(pairs) when is_map(pairs), do: pairs |> Map.to_list() |> from_map()

  def from_map([{k, v} | rest]) do
    query =
      Enum.reduce(rest, where(to_string(k), :eq, v), fn {k2, v2}, q ->
        and_where(q, to_string(k2), :eq, v2)
      end)

    to_query_string(query)
  end

  def from_map([]), do: ""

  @doc "Returns all supported operator atoms."
  @spec operators() :: [operator()]
  def operators, do: Map.keys(@operator_map)

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp append_clause(%__MODULE__{clauses: clauses} = query, combinator, field, operator, value) do
    new_clause = {combinator, {field, operator, value}}
    %{query | clauses: [new_clause | clauses]}
  end

  defp encode_clause({field, operator, value}) do
    "#{field}#{Map.fetch!(@operator_map, operator)}#{encode_value(value)}"
  end

  defp encode_value(value) when is_binary(value), do: value
  defp encode_value(value) when is_integer(value), do: Integer.to_string(value)
  defp encode_value(value) when is_float(value), do: Float.to_string(value)
  defp encode_value(true), do: "true"
  defp encode_value(false), do: "false"
  defp encode_value(nil), do: "null"
  defp encode_value(value), do: to_string(value)

  defp validate_operator!(op) when is_map_key(@operator_map, op), do: :ok

  defp validate_operator!(op) do
    raise ArgumentError,
          "Unknown Codat query operator: #{inspect(op)}. Valid: #{inspect(Map.keys(@operator_map))}"
  end
end
