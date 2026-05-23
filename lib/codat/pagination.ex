defmodule Codat.Pagination do
  @moduledoc """
  Pagination utilities for Codat list endpoints.

  All Codat list responses use a `pageNumber` / `pageSize` / `totalResults`
  envelope. This module provides a struct, lazy `Stream` pagination, and
  concurrent `fetch_all/2`.
  """

  alias Codat.Error

  @default_page_size 100
  @max_page_size 5_000

  @type page_opts :: [
          page: pos_integer(),
          page_size: pos_integer(),
          query: String.t(),
          order_by: String.t()
        ]

  @type t :: %__MODULE__{
          results: list(map()),
          page_number: pos_integer(),
          page_size: pos_integer(),
          total: non_neg_integer(),
          has_more?: boolean()
        }

  defstruct [:results, :page_number, :page_size, :total, :has_more?]

  @doc "Wraps a raw Codat list response body into a `%Codat.Pagination{}` struct."
  @spec from_response(map()) :: t()
  def from_response(body) when is_map(body) do
    page_number = Map.get(body, "pageNumber", 1)
    page_size = Map.get(body, "pageSize", @default_page_size)
    total = Map.get(body, "totalResults", 0)
    results = Map.get(body, "results", [])

    %__MODULE__{
      results: results,
      page_number: page_number,
      page_size: page_size,
      total: total,
      has_more?: page_number * page_size < total
    }
  end

  @doc "Converts `page_opts` keyword list into Req query params."
  @spec to_params(page_opts()) :: keyword()
  def to_params(opts) when is_list(opts) do
    page = Keyword.get(opts, :page, 1)
    page_size = min(Keyword.get(opts, :page_size, @default_page_size), @max_page_size)
    query = Keyword.get(opts, :query)
    order_by = Keyword.get(opts, :order_by)

    [pageNumber: page, pageSize: page_size]
    |> prepend_opt(query, :query)
    |> prepend_opt(order_by, :orderBy)
  end

  @doc "Returns a lazy `Stream` that fetches pages on demand."
  @spec stream((pos_integer() -> {:ok, t()} | {:error, Error.t()})) :: Enumerable.t()
  def stream(fetch_page) when is_function(fetch_page, 1) do
    Stream.resource(
      fn -> {1, true} end,
      fn acc -> stream_step(acc, fetch_page) end,
      fn _acc -> :ok end
    )
  end

  @doc "Like `stream/1` but raises on error."
  @spec stream!((pos_integer() -> {:ok, t()} | {:error, Error.t()}), String.t()) :: Enumerable.t()
  def stream!(fetch_page, resource_name \\ "resource") when is_function(fetch_page, 1) do
    Stream.resource(
      fn -> {1, true} end,
      fn acc -> stream_step_strict(acc, fetch_page, resource_name) end,
      fn _acc -> :ok end
    )
  end

  @doc """
  Fetches all pages concurrently and returns a flat list.

  ## Options

  - `:max_concurrency` — max concurrent page fetches (default: 5)
  - `:timeout` — per-task timeout in ms (default: 30_000)
  """
  @spec fetch_all(
          (pos_integer() -> {:ok, t()} | {:error, Error.t()}),
          keyword()
        ) :: {:ok, list(map())} | {:error, Error.t()}
  def fetch_all(fetch_page, opts \\ []) when is_function(fetch_page, 1) do
    with {:ok, first_page} <- fetch_page.(1) do
      if first_page.has_more? do
        fetch_remaining(first_page, fetch_page, opts)
      else
        {:ok, first_page.results}
      end
    end
  end

  @doc "Returns the default page size."
  @spec default_page_size() :: 100
  def default_page_size, do: @default_page_size

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp prepend_opt(params, nil, _key), do: params
  defp prepend_opt(params, value, key), do: [{key, value} | params]

  defp stream_step({_page, false}, _fetch_page), do: {:halt, :done}

  defp stream_step({page, true}, fetch_page) do
    case fetch_page.(page) do
      {:ok, %__MODULE__{results: results, has_more?: has_more?}} ->
        {results, {page + 1, has_more?}}

      {:error, _error} ->
        {:halt, :error}
    end
  end

  defp stream_step_strict({_page, false}, _fetch_page, _name), do: {:halt, :done}

  defp stream_step_strict({page, true}, fetch_page, resource_name) do
    case fetch_page.(page) do
      {:ok, %__MODULE__{results: results, has_more?: has_more?}} ->
        {results, {page + 1, has_more?}}

      {:error, %Error{} = error} ->
        raise "Failed streaming #{resource_name} at page #{page}: #{Error.message(error)}"
    end
  end

  defp fetch_remaining(first_page, fetch_page, opts) do
    max_concurrency = Keyword.get(opts, :max_concurrency, 5)
    timeout = Keyword.get(opts, :timeout, 30_000)
    total_pages = ceil(first_page.total / first_page.page_size)

    rest =
      2..total_pages
      |> Task.async_stream(fetch_page,
        max_concurrency: max_concurrency,
        timeout: timeout,
        on_timeout: :kill_task
      )
      |> Enum.reduce_while([], fn
        {:ok, {:ok, page}}, acc ->
          {:cont, acc ++ page.results}

        {:ok, {:error, error}}, _acc ->
          {:halt, {:error, error}}

        {:exit, reason}, _acc ->
          {:halt, {:error, %Error{type: :network_error, message: inspect(reason)}}}
      end)

    case rest do
      {:error, _reason} = err -> err
      other_results -> {:ok, first_page.results ++ other_results}
    end
  end
end
