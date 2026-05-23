defmodule Codat.HTTP.RequestContext do
  @moduledoc false

  @type t :: %__MODULE__{
          config: Codat.Config.t(),
          method: atom(),
          url: String.t(),
          api_key: String.t(),
          opts: keyword(),
          meta: map()
        }

  @enforce_keys [:config, :method, :url, :api_key, :opts, :meta]
  defstruct [:config, :method, :url, :api_key, :opts, :meta]
end

defmodule Codat.HTTP.Client do
  @moduledoc """
  Low-level HTTP client for the Codat API, built on `Req` + `Finch`.

  Handles authentication, retries, rate-limit awareness, telemetry, and
  structured `%Codat.Error{}` on all failure paths.
  Internal — use the high-level solution API modules instead.
  """

  alias Codat.Config
  alias Codat.Error
  alias Codat.HTTP.RequestContext
  alias Codat.HTTP.ResponseParser
  alias Codat.HTTP.RetryPolicy
  alias Codat.Telemetry

  require Logger

  @type method :: :get | :post | :put | :patch | :delete
  @type response :: {:ok, map() | list() | binary() | nil} | {:error, Error.t()}

  @doc "Performs a GET request."
  @spec get(Config.t(), String.t(), keyword()) :: response()
  def get(%Config{} = config, path, opts \\ []), do: request(config, :get, path, opts)

  @doc "Performs a POST request."
  @spec post(Config.t(), String.t(), map() | list() | binary(), keyword()) :: response()
  def post(%Config{} = config, path, body \\ %{}, opts \\ []) do
    request(config, :post, path, Keyword.put(opts, :body, body))
  end

  @doc "Performs a PUT request."
  @spec put(Config.t(), String.t(), map() | list(), keyword()) :: response()
  def put(%Config{} = config, path, body \\ %{}, opts \\ []) do
    request(config, :put, path, Keyword.put(opts, :body, body))
  end

  @doc "Performs a PATCH request."
  @spec patch(Config.t(), String.t(), map(), keyword()) :: response()
  def patch(%Config{} = config, path, body \\ %{}, opts \\ []) do
    request(config, :patch, path, Keyword.put(opts, :body, body))
  end

  @doc "Performs a DELETE request."
  @spec delete(Config.t(), String.t(), keyword()) :: response()
  def delete(%Config{} = config, path, opts \\ []), do: request(config, :delete, path, opts)

  # ---------------------------------------------------------------------------
  # Core
  # ---------------------------------------------------------------------------

  defp request(%Config{} = config, method, path, opts) do
    url = build_url(config.base_url, path)
    api_key = Config.resolve_api_key!(config)

    meta = %{
      method: method,
      url: url,
      api_module: Keyword.get(opts, :api_module, :unknown),
      operation: Keyword.get(opts, :operation, :unknown)
    }

    ctx = %RequestContext{
      config: config,
      method: method,
      url: url,
      api_key: api_key,
      opts: opts,
      meta: Telemetry.emit_start(meta)
    }

    execute(ctx, 0)
  end

  defp execute(%RequestContext{} = ctx, attempt) do
    result = safe_request(ctx)
    handle_result(result, ctx, attempt)
  end

  @spec safe_request(RequestContext.t()) ::
          {:ok, Req.Response.t()}
          | {:error, Exception.t()}
          | {:exception, Exception.t()}
  defp safe_request(%RequestContext{} = ctx) do
    req = build_req(ctx)

    try do
      Req.request(req)
    rescue
      exc -> {:exception, exc}
    end
  end

  defp handle_result({:exception, exc}, %RequestContext{} = ctx, attempt) do
    error = Error.from_exception(exc)
    Telemetry.emit_stop(ctx.meta, nil, :error)
    maybe_retry(ctx, attempt, error)
  end

  defp handle_result(
         {:ok, %Req.Response{status: status} = response},
         %RequestContext{} = ctx,
         _attempt
       )
       when status in 200..299 do
    Telemetry.emit_stop(ctx.meta, status, :ok)
    ResponseParser.parse_success(response)
  end

  defp handle_result(
         {:ok, %Req.Response{status: 429} = response},
         %RequestContext{} = ctx,
         attempt
       ) do
    error = response |> ResponseParser.response_to_map() |> Error.from_response()

    retry_ms = error.retry_after || ctx.config.rate_limit_retry_delay

    Telemetry.emit_rate_limit(ctx.url, retry_ms)
    Telemetry.emit_stop(ctx.meta, 429, :error)

    maybe_retry_after(ctx, attempt, error, retry_ms)
  end

  defp handle_result(
         {:ok, %Req.Response{status: status} = response},
         %RequestContext{} = ctx,
         attempt
       )
       when status >= 500 do
    error = response |> ResponseParser.response_to_map() |> Error.from_response()

    Telemetry.emit_stop(ctx.meta, status, :error)

    maybe_retry(ctx, attempt, error)
  end

  defp handle_result(
         {:ok, %Req.Response{} = response},
         %RequestContext{} = ctx,
         _attempt
       ) do
    error = response |> ResponseParser.response_to_map() |> Error.from_response()

    Telemetry.emit_stop(ctx.meta, response.status, :error)

    {:error, error}
  end

  defp handle_result({:error, exc}, %RequestContext{} = ctx, attempt)
       when is_exception(exc) do
    error = Error.from_exception(exc)

    Telemetry.emit_stop(ctx.meta, nil, :error)

    maybe_retry(ctx, attempt, error)
  end

  # ---------------------------------------------------------------------------
  # Retry
  # ---------------------------------------------------------------------------

  defp maybe_retry(%RequestContext{} = ctx, attempt, error) do
    if Error.retryable?(error) and attempt < ctx.config.max_retries do
      delay = RetryPolicy.backoff_delay(ctx.config, attempt)

      Telemetry.emit_retry(ctx.url, attempt + 1, delay, error.type)

      Process.sleep(delay)

      execute(ctx, attempt + 1)
    else
      {:error, error}
    end
  end

  defp maybe_retry_after(%RequestContext{} = ctx, attempt, error, retry_ms) do
    if attempt < ctx.config.max_retries do
      Telemetry.emit_retry(ctx.url, attempt + 1, retry_ms, :rate_limited)

      Process.sleep(retry_ms)

      execute(ctx, attempt + 1)
    else
      {:error, error}
    end
  end

  # ---------------------------------------------------------------------------
  # Request building
  # ---------------------------------------------------------------------------

  defp build_req(%RequestContext{
         config: config,
         method: method,
         url: url,
         api_key: api_key,
         opts: opts
       }) do
    body = Keyword.get(opts, :body)
    is_binary_body = is_binary(body)

    base_opts = [
      method: method,
      url: url,
      headers: build_headers(api_key, opts, is_binary_body),
      params: Keyword.get(opts, :params, []),
      receive_timeout: config.http_timeout,
      connect_options: [timeout: config.http_connect_timeout],
      finch: config.finch_name,
      retry: false,
      http_errors: :return
    ]

    case body do
      nil -> Req.new(base_opts)
      bin when is_binary(bin) -> base_opts |> Keyword.put(:body, bin) |> Req.new()
      other -> base_opts |> Keyword.put(:json, other) |> Req.new()
    end
  end

  defp build_headers(api_key, opts, binary_body?) do
    extra = Keyword.get(opts, :headers, [])
    accept = if binary_body?, do: "application/octet-stream", else: "application/json"

    [
      {"authorization", Config.auth_header(api_key)},
      {"accept", accept},
      {"user-agent", user_agent()}
      | extra
    ]
  end

  defp user_agent do
    version = :codat |> Application.spec(:vsn) |> to_string()
    "codat-elixir/#{version} elixir/#{System.version()}"
  end

  defp build_url(base_url, "/" <> _rest = path),
    do: String.trim_trailing(base_url, "/") <> path

  defp build_url(base_url, path),
    do: String.trim_trailing(base_url, "/") <> "/" <> path
end
