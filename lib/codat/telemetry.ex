defmodule Codat.Telemetry do
  @moduledoc """
  Telemetry integration for the Codat client.

  ## Events

  - `[:codat, :request, :start]` — before each HTTP request
  - `[:codat, :request, :stop]` — after each HTTP request
  - `[:codat, :request, :exception]` — on unhandled exceptions
  - `[:codat, :retry, :attempt]` — on each retry
  - `[:codat, :rate_limit, :hit]` — on 429 responses
  """

  require Logger

  @events [
    [:codat, :request, :start],
    [:codat, :request, :stop],
    [:codat, :request, :exception],
    [:codat, :retry, :attempt],
    [:codat, :rate_limit, :hit]
  ]

  @doc "Returns all telemetry event names emitted by this library."
  # Dialyzer knows the exact compile-time value; the semantic spec is correct.
  @dialyzer {:nowarn_function, events: 0}
  @spec events() :: nonempty_list(nonempty_list(atom()))
  def events, do: @events

  @doc "Attaches a default structured logger to all Codat telemetry events."
  @spec attach_default_logger(Logger.level()) :: :ok | {:error, :already_exists}
  def attach_default_logger(level \\ :debug) do
    :telemetry.attach_many(
      "codat-default-logger",
      @events,
      &__MODULE__.handle_event/4,
      %{level: level}
    )
  end

  @doc "Detaches the default logger."
  @spec detach_default_logger() :: :ok | {:error, :not_found}
  def detach_default_logger do
    :telemetry.detach("codat-default-logger")
  end

  @doc false
  def handle_event([:codat, :request, :start], _measurements, meta, %{level: level}) do
    Logger.log(level, fn -> "[Codat] #{String.upcase(to_string(meta.method))} #{meta.url}" end)
  end

  def handle_event([:codat, :request, :stop], %{duration: duration, status_code: code}, meta, %{
        level: level
      }) do
    ms = System.convert_time_unit(duration, :native, :millisecond)

    Logger.log(level, fn ->
      "[Codat] #{String.upcase(to_string(meta.method))} #{meta.url} " <>
        "→ #{code} #{meta.result} (#{ms}ms) [#{meta.api_module}.#{meta.operation}]"
    end)
  end

  def handle_event(
        [:codat, :request, :exception],
        %{duration: duration},
        %{kind: kind, reason: reason},
        _config
      ) do
    ms = System.convert_time_unit(duration, :native, :millisecond)
    Logger.error("[Codat] Exception #{kind} after #{ms}ms: #{inspect(reason)}")
  end

  def handle_event(
        [:codat, :retry, :attempt],
        %{attempt: attempt, delay_ms: delay_ms},
        %{reason: reason, url: url},
        %{level: level}
      ) do
    Logger.log(level, fn ->
      "[Codat] Retry attempt #{attempt} in #{delay_ms}ms for #{url} (reason: #{inspect(reason)})"
    end)
  end

  def handle_event([:codat, :rate_limit, :hit], %{retry_after_ms: retry_after_ms}, %{url: url}, %{
        level: level
      }) do
    Logger.log(level, fn ->
      "[Codat] Rate limited on #{url}, retrying after #{retry_after_ms}ms"
    end)
  end

  def handle_event(_event_name, _measurements, _meta, _config), do: :ok

  @doc false
  @spec emit_start(%{atom() => term()}) :: %{atom() => term()}
  def emit_start(meta) do
    start_time = System.monotonic_time()
    :telemetry.execute([:codat, :request, :start], %{system_time: System.system_time()}, meta)
    Map.put(meta, :_start_time, start_time)
  end

  @doc false
  @spec emit_stop(map(), non_neg_integer() | nil, :ok | :error) :: :ok
  def emit_stop(meta, status_code, result) do
    duration = System.monotonic_time() - Map.get(meta, :_start_time, System.monotonic_time())

    :telemetry.execute(
      [:codat, :request, :stop],
      %{duration: duration, status_code: status_code},
      Map.merge(meta, %{result: result})
    )
  end

  @doc false
  @spec emit_retry(String.t(), non_neg_integer(), non_neg_integer(), term()) :: :ok
  def emit_retry(url, attempt, delay_ms, reason) do
    :telemetry.execute([:codat, :retry, :attempt], %{attempt: attempt, delay_ms: delay_ms}, %{
      url: url,
      reason: reason
    })
  end

  @doc false
  @spec emit_rate_limit(String.t(), non_neg_integer()) :: :ok
  def emit_rate_limit(url, retry_after_ms) do
    :telemetry.execute([:codat, :rate_limit, :hit], %{retry_after_ms: retry_after_ms}, %{url: url})
  end
end
