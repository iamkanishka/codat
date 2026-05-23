defmodule Codat.RateLimit do
  @moduledoc """
  Rate limit information extracted from Codat API response headers.

  ## Headers

  | Header                   | Description                                         |
  |--------------------------|-----------------------------------------------------|
  | `X-Rate-Limit-Limit`     | Daily request allowance (`1000 × (1 + ACCs)`)       |
  | `X-Rate-Limit-Remaining` | Requests remaining today                            |
  | `X-Rate-Limit-Reset`     | Unix timestamp when the limit resets (00:00 UTC)    |

  > **ACCs** = Active Connected Companies.
  """

  @type t :: %__MODULE__{
          limit: non_neg_integer() | nil,
          remaining: non_neg_integer() | nil,
          reset_timestamp: non_neg_integer() | nil,
          resets_at: DateTime.t() | nil,
          exhausted?: boolean()
        }

  defstruct [
    :limit,
    :remaining,
    :reset_timestamp,
    :resets_at,
    exhausted?: false
  ]

  @doc """
  Parses rate limit info from a list of HTTP response headers.
  Returns `nil` if no rate limit headers are present.
  """
  @spec from_headers(list({String.t(), String.t()})) :: t() | nil
  def from_headers(headers) when is_list(headers) do
    normalized = Map.new(headers, fn {k, v} -> {String.downcase(k), v} end)

    limit = parse_int(normalized["x-rate-limit-limit"])
    remaining = parse_int(normalized["x-rate-limit-remaining"])
    reset_timestamp = parse_int(normalized["x-rate-limit-reset"])

    if is_nil(limit) and is_nil(remaining) and is_nil(reset_timestamp) do
      nil
    else
      %__MODULE__{
        limit: limit,
        remaining: remaining,
        reset_timestamp: reset_timestamp,
        resets_at: to_datetime(reset_timestamp),
        exhausted?: remaining == 0
      }
    end
  end

  @doc """
  Returns `true` if fewer than `threshold` requests remain today.

  ## Options

  - `:threshold` — the minimum remaining requests (default: 100)
  """
  @spec approaching?(t(), keyword()) :: boolean()
  def approaching?(rate_limit, opts \\ [])

  def approaching?(%__MODULE__{remaining: remaining}, opts) when is_integer(remaining) do
    threshold = Keyword.get(opts, :threshold, 100)
    remaining <= threshold
  end

  def approaching?(_rate_limit, _opts), do: false

  @doc "Returns the number of seconds until the rate limit resets, or `nil`."
  @spec seconds_until_reset(t()) :: non_neg_integer() | nil
  def seconds_until_reset(%__MODULE__{resets_at: nil}), do: nil

  def seconds_until_reset(%__MODULE__{resets_at: resets_at}) do
    resets_at
    |> DateTime.diff(DateTime.utc_now(), :second)
    |> max(0)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp parse_int(nil), do: nil

  defp parse_int(str) when is_binary(str) do
    case Integer.parse(str) do
      {n, _rest} -> n
      :error -> nil
    end
  end

  defp to_datetime(nil), do: nil

  defp to_datetime(unix_seconds) when is_integer(unix_seconds) do
    DateTime.from_unix!(unix_seconds)
  end
end
