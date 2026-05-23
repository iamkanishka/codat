defmodule Codat.HTTP.ResponseParser do
  @moduledoc false

  # Internal: parses raw Req responses into the {:ok, body} | {:error, ...} shape.

  @type response_body :: map() | list()

  @type headers :: %{optional(binary()) => [binary()]}

  @spec parse_success(Req.Response.t()) ::
          {:ok, map() | list() | binary() | nil}
  def parse_success(%Req.Response{status: 204}), do: {:ok, nil}

  def parse_success(%Req.Response{body: body})
      when is_map(body) or is_list(body),
      do: {:ok, body}

  def parse_success(%Req.Response{body: ""}), do: {:ok, nil}

  def parse_success(%Req.Response{body: body}) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, decoded} -> {:ok, decoded}
      {:error, _reason} -> {:ok, body}
    end
  end

  def parse_success(_response), do: {:ok, nil}

  @spec response_to_map(Req.Response.t()) :: %{
          status: integer(),
          body: response_body(),
          headers: headers()
        }
  def response_to_map(%Req.Response{
        status: status,
        body: body,
        headers: headers
      }) do
    %{
      status: status,
      body: decode_body(body),
      headers: headers
    }
  end

  defp decode_body(body) when is_map(body) or is_list(body), do: body

  defp decode_body(body) when is_binary(body) and body != "" do
    case Jason.decode(body) do
      {:ok, decoded} -> decoded
      {:error, _reason} -> %{}
    end
  end

  defp decode_body(_body), do: %{}
end
