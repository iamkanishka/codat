defmodule Codat.Webhooks.Plug do
  @moduledoc """
  A `Plug` that handles incoming Codat webhook events.

  Reads and caches the raw request body, verifies the Svix HMAC signature,
  decodes JSON, and dispatches to your `Codat.Webhooks.Handler` implementation.

  ## Setup in Phoenix

      forward "/webhooks/codat", Codat.Webhooks.Plug,
        secret: System.get_env("CODAT_WEBHOOK_SECRET"),
        handler: MyApp.CodatWebhookHandler

  ## Options

  - `:secret` (**required**) — your `whsec_...` signing secret
  - `:handler` (**required**) — module implementing `Codat.Webhooks.Handler`
  - `:path` — only handle requests matching this path
  - `:tolerance` — max webhook age in seconds (default: 300)
  - `:halt_on_error` — return 500 on handler errors (default: false)
  - `:log_level` — log level for events (default: `:info`)
  - `:raw_body_key` — private key where raw body is cached (default: `:raw_body`)
  """

  @behaviour Plug

  require Logger

  alias Codat.Webhooks.Verifier
  alias Plug.Conn

  @impl Plug
  def init(opts) do
    secret = Keyword.fetch!(opts, :secret)
    handler = Keyword.fetch!(opts, :handler)
    validate_handler!(handler)

    %{
      secret: secret,
      handler: handler,
      path: Keyword.get(opts, :path),
      tolerance: Keyword.get(opts, :tolerance, 300),
      halt_on_error: Keyword.get(opts, :halt_on_error, false),
      log_level: Keyword.get(opts, :log_level, :info),
      raw_body_key: Keyword.get(opts, :raw_body_key, :raw_body)
    }
  end

  @impl Plug
  def call(conn, config) do
    if path_matches?(conn, config.path) do
      handle_webhook(conn, config)
    else
      conn
    end
  end

  # ---------------------------------------------------------------------------
  # Private — orchestration
  # ---------------------------------------------------------------------------

  defp handle_webhook(conn, config) do
    case process_request(conn, config) do
      {:ok, conn, event_type, payload, metadata} ->
        dispatch_event(conn, config, event_type, payload, metadata)

      {:error, conn, status, message} ->
        respond(conn, status, message)
    end
  end

  defp process_request(conn, config) do
    with {:ok, conn, raw_body} <- read_body(conn, config.raw_body_key),
         :ok <-
           Verifier.verify(config.secret, raw_body, conn.req_headers, tolerance: config.tolerance),
         {:ok, payload} <- decode_payload(raw_body),
         {:ok, event_type} <- extract_event_type(payload) do
      {:ok, conn, event_type, payload, build_metadata(conn)}
    else
      {:error, :missing_headers} -> {:error, conn, 400, "Missing webhook signature headers"}
      {:error, :invalid_signature} -> {:error, conn, 401, "Invalid signature"}
      {:error, :expired} -> {:error, conn, 401, "Webhook expired"}
      {:error, :invalid_timestamp} -> {:error, conn, 400, "Invalid timestamp header"}
      {:error, :invalid_secret} -> {:error, conn, 500, "Internal configuration error"}
      {:error, :json_decode_failed} -> {:error, conn, 400, "Invalid JSON body"}
      {:error, :missing_event_type} -> {:error, conn, 400, "Missing eventType field"}
      {:error, :body_read_error} -> {:error, conn, 500, "Failed to read request body"}
    end
  end

  defp read_body(conn, raw_body_key) do
    case Map.get(conn.private, raw_body_key) do
      cached when is_binary(cached) ->
        {:ok, conn, cached}

      nil ->
        case Conn.read_body(conn) do
          {:ok, body, updated_conn} -> {:ok, updated_conn, body}
          {:more, _partial, _conn} -> {:error, :body_read_error}
          {:error, _reason} -> {:error, :body_read_error}
        end
    end
  end

  defp decode_payload(raw_body) do
    case Jason.decode(raw_body) do
      {:ok, payload} when is_map(payload) -> {:ok, payload}
      _non_map -> {:error, :json_decode_failed}
    end
  end

  defp extract_event_type(%{"eventType" => type}) when is_binary(type) and type != "" do
    {:ok, type}
  end

  defp extract_event_type(_payload), do: {:error, :missing_event_type}

  defp build_metadata(conn) do
    headers = Map.new(conn.req_headers)

    %{
      message_id: headers["svix-id"] || headers["webhook-id"] || generate_message_id(),
      timestamp: parse_header_int(headers["svix-timestamp"] || headers["webhook-timestamp"], 0),
      attempt_number:
        parse_header_int(headers["svix-attempt-num"] || headers["webhook-attempt"], 1)
    }
  end

  defp parse_header_int(nil, default), do: default

  defp parse_header_int(value, default) do
    case Integer.parse(value) do
      {n, _rest} -> n
      :error -> default
    end
  end

  # ---------------------------------------------------------------------------
  # Private — dispatch
  # ---------------------------------------------------------------------------

  defp dispatch_event(conn, config, event_type, payload, metadata) do
    Logger.log(config.log_level, fn ->
      "[Codat.Webhooks] #{event_type} (msg: #{metadata.message_id}, attempt: #{metadata.attempt_number})"
    end)

    result = invoke_handler(config.handler, event_type, payload, metadata)
    respond_to_result(conn, config, event_type, result)
  end

  defp invoke_handler(handler, event_type, payload, metadata) do
    handler.handle_event(event_type, payload, metadata)
  rescue
    exc ->
      stacktrace = __STACKTRACE__
      maybe_call_on_exception(handler, event_type, payload, exc, stacktrace)
      {:error, exc}
  end

  defp maybe_call_on_exception(handler, event_type, payload, exc, stacktrace) do
    if function_exported?(handler, :on_exception, 4) do
      handler.on_exception(event_type, payload, exc, stacktrace)
    else
      Logger.error(
        "[Codat.Webhooks.Plug] Exception in #{inspect(handler)} for #{event_type}: #{Exception.message(exc)}"
      )
    end
  end

  defp respond_to_result(conn, _config, _event_type, :ok), do: respond(conn, 200, "OK")

  defp respond_to_result(conn, config, event_type, {:error, reason}) do
    if config.halt_on_error do
      Logger.error("[Codat.Webhooks.Plug] Handler error for #{event_type}: #{inspect(reason)}")
      respond(conn, 500, "Handler error")
    else
      Logger.warning(
        "[Codat.Webhooks.Plug] Handler error for #{event_type}: #{inspect(reason)}. Returning 200."
      )

      respond(conn, 200, "OK")
    end
  end

  defp respond_to_result(conn, _config, event_type, {:retry, reason}) do
    Logger.warning("[Codat.Webhooks.Plug] Retry requested for #{event_type}: #{inspect(reason)}")
    respond(conn, 500, "Retry requested")
  end

  defp respond(conn, status, body) do
    conn
    |> Conn.put_resp_content_type("application/json")
    |> Conn.send_resp(status, Jason.encode!(%{status: status, message: body}))
    |> Conn.halt()
  end

  defp path_matches?(_conn, nil), do: true
  defp path_matches?(%Conn{request_path: path}, expected), do: path == expected

  defp validate_handler!(handler) do
    unless is_atom(handler) and Code.ensure_loaded?(handler) do
      raise ArgumentError,
            "Codat.Webhooks.Plug :handler must implement Codat.Webhooks.Handler. Got: #{inspect(handler)}"
    end
  end

  defp generate_message_id do
    16 |> :crypto.strong_rand_bytes() |> Base.encode16(case: :lower)
  end
end

defmodule Codat.Webhooks.BodyReader do
  @moduledoc """
  A custom body reader for `Plug.Parsers` that preserves the raw request body
  in `conn.private[:raw_body]` for webhook signature verification.

  ## Usage

      plug Plug.Parsers,
        parsers: [:urlencoded, :multipart, :json],
        pass: ["*/*"],
        body_reader: {Codat.Webhooks.BodyReader, :read_body, []},
        json_decoder: Jason
  """

  @doc false
  def read_body(conn, opts) do
    case Plug.Conn.read_body(conn, opts) do
      {:ok, body, updated_conn} ->
        {:ok, body, Plug.Conn.put_private(updated_conn, :raw_body, body)}

      {:more, body, updated_conn} ->
        {:more, body, Plug.Conn.put_private(updated_conn, :raw_body, body)}

      error ->
        error
    end
  end
end
