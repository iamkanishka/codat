defmodule Codat.Platform.Integrations do
  @moduledoc """
  Browse and manage available Codat integrations.

  Integrations are the accounting, banking, and commerce platforms that Codat
  supports. Use this module to discover platform keys for creating connections
  and to check feature support per integration.

  ## Common Integration Keys

  | Key     | Platform                    | Type       |
  |---------|-----------------------------|------------|
  | `gbol`  | QuickBooks Online           | Accounting |
  | `hyvw`  | Xero                        | Accounting |
  | `fbrh`  | Sage Business Cloud         | Accounting |
  | `tqwq`  | Sage Intacct                | Accounting |
  | `zsth`  | NetSuite                    | Accounting |
  | `dfcm`  | FreeAgent                   | Accounting |
  | `sqpq`  | Freshbooks                  | Accounting |
  | `bxws`  | MYOB Business               | Accounting |
  | `djkp`  | Wave Financials             | Accounting |
  | `gwuq`  | Monzo                       | Banking    |
  | `qhkq`  | Plaid                       | Banking    |

  ## Example

      {:ok, page} = Codat.Platform.Integrations.list(client)
      qbo = Enum.find(page.results, &(&1["key"] == "gbol"))
      qbo["name"]        # => "QuickBooks Online"
      qbo["enabled"]     # => true
      qbo["sourceType"]  # => "Accounting"

  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  alias Codat.Platform.Shared
  import Codat.API, only: [resolve_client: 1]

  @base_path "/integrations"

  # ---------------------------------------------------------------------------
  # List
  # ---------------------------------------------------------------------------

  @doc """
  Returns a paginated list of all available Codat integrations.

  ## Options

  - `:page`, `:page_size` — pagination
  - `:query` — filter, e.g. `"sourceType=Accounting"` or `"enabled=true"`
  - `:order_by` — sort field

  ## Example

      # All accounting integrations
      {:ok, page} = Codat.Platform.Integrations.list(client,
        query: "sourceType=Accounting&&enabled=true"
      )

  """
  @spec list(Client.t() | keyword(), keyword()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, opts) do
    Shared.paginated_get(client.config, @base_path, opts, __MODULE__, :list)
  end

  def list(opts, []) when is_list(opts), do: list(resolve_client(opts), opts)

  # ---------------------------------------------------------------------------
  # Get
  # ---------------------------------------------------------------------------

  @doc """
  Fetches a single integration by its platform key.

  ## Example

      {:ok, integration} = Codat.Platform.Integrations.get(client, "gbol")
      integration["name"]         # => "QuickBooks Online"
      integration["sourceType"]   # => "Accounting"
      integration["enabled"]      # => true
      integration["datatypes"]    # => [%{"datatype" => "invoices", "supportedFeatures" => [...]}]

  """
  @spec get(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_key, key_or_opts \\ [])

  def get(%Client{} = client, key) when is_binary(key) do
    Codat.HTTP.Client.get(client.config, "#{@base_path}/#{key}",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(key, opts) when is_binary(key), do: get(resolve_client(opts), key)

  # ---------------------------------------------------------------------------
  # Get branding
  # ---------------------------------------------------------------------------

  @doc """
  Returns the branding assets (logo, icon, colours) for an integration.

  Useful for building integration selector UIs.

  ## Example

      {:ok, branding} = Codat.Platform.Integrations.get_branding(client, "gbol")
      branding["logo"]["full"]["source"]  # => "https://..."
      branding["button"]["backgroundColor"]  # => "#2CA01C"

  """
  @spec get_branding(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_branding(client_or_key, key_or_opts \\ [])

  def get_branding(%Client{} = client, key) when is_binary(key) do
    Codat.HTTP.Client.get(client.config, "#{@base_path}/#{key}/branding",
      api_module: __MODULE__,
      operation: :get_branding
    )
  end

  def get_branding(key, opts) when is_binary(key), do: get_branding(resolve_client(opts), key)
end
