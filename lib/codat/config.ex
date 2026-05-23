defmodule Codat.Config do
  @moduledoc """
  Configuration management for the Codat client.

  ## Configuration Options

  All options can be set globally in `config.exs` or overridden per-client at runtime.

      config :codat,
        api_key: System.get_env("CODAT_API_KEY"),
        base_url: "https://api.codat.io",
        http_timeout: 30_000,
        max_retries: 3

  ## Per-Request Overrides

  Pass a `%Codat.Client{}` struct with your overrides to any API function:

      client = Codat.Client.new(api_key: "...", http_timeout: 60_000)
      Codat.Platform.Companies.list(client)

  """

  @options_schema NimbleOptions.new!(
                    api_key: [
                      type: :string,
                      required: false,
                      doc:
                        "Codat API key (raw, not Base64-encoded). " <>
                          "Can also be set via the CODAT_API_KEY env var."
                    ],
                    base_url: [
                      type: :string,
                      default: "https://api.codat.io",
                      doc: "Base URL for all API requests."
                    ],
                    http_timeout: [
                      type: :non_neg_integer,
                      default: 30_000,
                      doc: "HTTP response timeout in milliseconds."
                    ],
                    http_connect_timeout: [
                      type: :non_neg_integer,
                      default: 5_000,
                      doc: "TCP connect timeout in milliseconds."
                    ],
                    pool_size: [
                      type: :pos_integer,
                      default: 10,
                      doc: "Number of connections in the Finch pool."
                    ],
                    pool_count: [
                      type: :pos_integer,
                      default: 1,
                      doc: "Number of Finch connection pools."
                    ],
                    max_retries: [
                      type: :non_neg_integer,
                      default: 3,
                      doc: "Maximum number of retries on transient errors."
                    ],
                    retry_base_delay: [
                      type: :pos_integer,
                      default: 500,
                      doc: "Base delay (ms) for exponential backoff."
                    ],
                    retry_max_delay: [
                      type: :pos_integer,
                      default: 10_000,
                      doc: "Maximum delay (ms) cap for exponential backoff."
                    ],
                    rate_limit_retry_delay: [
                      type: :pos_integer,
                      default: 60_000,
                      doc: "How long to wait (ms) on a 429 before retrying."
                    ],
                    json_library: [
                      type: :atom,
                      default: Jason,
                      doc: "JSON encoding/decoding library module."
                    ],
                    finch_name: [
                      type: :atom,
                      default: Codat.Finch,
                      doc: "The name of the Finch process to use."
                    ]
                  )

  @type t :: %__MODULE__{
          api_key: String.t() | nil,
          base_url: String.t(),
          http_timeout: non_neg_integer(),
          http_connect_timeout: non_neg_integer(),
          pool_size: pos_integer(),
          pool_count: pos_integer(),
          max_retries: non_neg_integer(),
          retry_base_delay: pos_integer(),
          retry_max_delay: pos_integer(),
          rate_limit_retry_delay: pos_integer(),
          json_library: module(),
          finch_name: atom()
        }

  defstruct [
    :api_key,
    base_url: "https://api.codat.io",
    http_timeout: 30_000,
    http_connect_timeout: 5_000,
    pool_size: 10,
    pool_count: 1,
    max_retries: 3,
    retry_base_delay: 500,
    retry_max_delay: 10_000,
    rate_limit_retry_delay: 60_000,
    json_library: Jason,
    finch_name: Codat.Finch
  ]

  @doc """
  Returns the NimbleOptions schema for documentation and external validation.
  """
  @spec options_schema() :: NimbleOptions.t()
  def options_schema, do: @options_schema

  @doc """
  Builds a validated `%Codat.Config{}` by merging application config, env vars,
  and any runtime keyword overrides (highest priority wins).

  Raises `NimbleOptions.ValidationError` on invalid options.

  ## Examples

      iex> Codat.Config.new(api_key: "my_key")
      %Codat.Config{api_key: "my_key", base_url: "https://api.codat.io", ...}

  """
  @spec new(keyword()) :: t()
  def new(overrides \\ []) do
    app_config = Application.get_all_env(:codat)
    env_api_key = System.get_env("CODAT_API_KEY")

    merged =
      []
      |> merge_if_present(app_config)
      |> merge_if_present(if(env_api_key, do: [api_key: env_api_key], else: []))
      |> merge_if_present(overrides)

    validated = NimbleOptions.validate!(merged, @options_schema)
    struct!(__MODULE__, validated)
  end

  @doc """
  Returns the encoded `Authorization` header value for the given API key.
  The Codat API requires `Basic <base64(api_key)>`.
  """
  @spec auth_header(String.t()) :: String.t()
  def auth_header(api_key) when is_binary(api_key) do
    encoded = Base.encode64(api_key)
    "Basic #{encoded}"
  end

  @doc """
  Returns the resolved API key, checking config struct then CODAT_API_KEY env var.
  Raises if no key is available.
  """
  @spec resolve_api_key!(t()) :: String.t()
  def resolve_api_key!(%__MODULE__{api_key: key}) when is_binary(key) and key != "", do: key

  def resolve_api_key!(%__MODULE__{api_key: _invalid_key}) do
    case System.get_env("CODAT_API_KEY") do
      key when is_binary(key) and key != "" ->
        key

      _missing ->
        raise ArgumentError, """
        No Codat API key found. Provide one via:

          1. The :api_key option when calling Codat.Client.new/1
          2. config :codat, api_key: "..."
          3. The CODAT_API_KEY environment variable
        """
    end
  end

  # ---------------------------------------------------------------------------
  # Private helpers
  # ---------------------------------------------------------------------------

  defp merge_if_present(base, []), do: base
  defp merge_if_present(base, nil), do: base
  defp merge_if_present(base, additions), do: Keyword.merge(base, additions)
end
