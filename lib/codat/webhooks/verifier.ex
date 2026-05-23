defmodule Codat.Webhooks.Verifier do
  @moduledoc """
  Verify the authenticity and integrity of incoming Codat webhook payloads.

  Codat signs deliveries using the Svix HMAC-SHA256 standard.
  Verification covers authenticity, integrity, and replay protection.

  ## Usage

      case Codat.Webhooks.Verifier.verify(secret, raw_body, headers) do
        :ok -> # authentic and recent — process the event
        {:error, :invalid_signature} -> # reject — not from Codat
        {:error, :expired} -> # reject — possible replay attack
        {:error, :missing_headers} -> # reject — required headers absent
      end
  """

  @type verify_error ::
          :missing_headers
          | :invalid_signature
          | :expired
          | :invalid_timestamp
          | :invalid_secret

  @default_tolerance_seconds 300

  @doc """
  Verifies a Codat webhook payload against its signature headers.

  ## Options

  - `:tolerance` — max age in seconds (default: #{@default_tolerance_seconds})
  - `:now` — override the current timestamp for testing (Unix seconds)
  """
  @spec verify(String.t(), binary(), map() | list(), keyword()) ::
          :ok | {:error, verify_error()}
  def verify(secret, raw_body, headers, opts \\ [])

  def verify(secret, raw_body, headers, opts)
      when is_binary(secret) and is_binary(raw_body) do
    tolerance = Keyword.get(opts, :tolerance, @default_tolerance_seconds)
    now = Keyword.get(opts, :now, System.system_time(:second))

    with {:ok, key} <- decode_secret(secret),
         {:ok, {msg_id, timestamp_str, signatures}} <- extract_headers(headers),
         {:ok, timestamp} <- parse_timestamp(timestamp_str),
         :ok <- check_freshness(timestamp, now, tolerance) do
      verify_signature(key, msg_id, timestamp_str, raw_body, signatures)
    end
  end

  @doc "Like `verify/4` but raises `Codat.Webhooks.VerificationError` on failure."
  @spec verify!(String.t(), binary(), map() | list(), keyword()) :: :ok
  def verify!(secret, raw_body, headers, opts \\ []) do
    case verify(secret, raw_body, headers, opts) do
      :ok ->
        :ok

      {:error, reason} ->
        raise Codat.Webhooks.VerificationError,
          message: "Webhook verification failed: #{reason}",
          reason: reason
    end
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp decode_secret("whsec_" <> encoded) do
    case Base.decode64(encoded) do
      {:ok, key} -> {:ok, key}
      :error -> {:error, :invalid_secret}
    end
  end

  defp decode_secret(raw) when is_binary(raw) do
    case Base.decode64(raw) do
      {:ok, key} -> {:ok, key}
      :error -> {:ok, raw}
    end
  end

  defp extract_headers(headers) when is_list(headers) do
    headers
    |> Enum.map(fn {k, v} -> {k |> to_string() |> String.downcase(), v} end)
    |> Map.new()
    |> extract_headers()
  end

  defp extract_headers(headers) when is_map(headers) do
    normalized = Map.new(headers, fn {k, v} -> {String.downcase(to_string(k)), v} end)
    msg_id = normalized["svix-id"] || normalized["webhook-id"]
    timestamp = normalized["svix-timestamp"] || normalized["webhook-timestamp"]
    signature = normalized["svix-signature"] || normalized["webhook-signature"]

    if msg_id && timestamp && signature do
      {:ok, {msg_id, timestamp, parse_signatures(signature)}}
    else
      {:error, :missing_headers}
    end
  end

  defp parse_signatures(sig_header) when is_binary(sig_header) do
    sig_header
    |> String.split(" ")
    |> Enum.flat_map(&decode_svix_signature/1)
  end

  defp decode_svix_signature(sig) do
    case String.split(sig, ",", parts: 2) do
      ["v1", encoded] ->
        case Base.decode64(encoded) do
          {:ok, bytes} -> [bytes]
          _decode_err -> []
        end

      _non_v1 ->
        []
    end
  end

  defp parse_timestamp(ts_str) when is_binary(ts_str) do
    case Integer.parse(ts_str) do
      {ts, ""} -> {:ok, ts}
      _invalid -> {:error, :invalid_timestamp}
    end
  end

  defp check_freshness(timestamp, now, tolerance) do
    if abs(now - timestamp) <= tolerance, do: :ok, else: {:error, :expired}
  end

  defp verify_signature(key, msg_id, timestamp_str, body, candidate_signatures) do
    signed_content = "#{msg_id}.#{timestamp_str}.#{body}"
    expected = :crypto.mac(:hmac, :sha256, key, signed_content)

    if Enum.any?(candidate_signatures, &constant_time_equal?(&1, expected)) do
      :ok
    else
      {:error, :invalid_signature}
    end
  end

  defp constant_time_equal?(a, b) do
    byte_size(a) == byte_size(b) and :crypto.hash_equals(a, b)
  end
end

defmodule Codat.Webhooks.VerificationError do
  @moduledoc "Raised when webhook signature verification fails via `verify!/4`."
  defexception [:message, :reason]

  @impl Exception
  def message(%{message: msg}), do: msg
end
