defmodule Codat.Platform.Connections do
  @moduledoc """
  Manage data connections between companies and their accounting/banking platforms.

  A **connection** links a Codat company to a specific data source
  (e.g., QuickBooks Online, Xero, Sage Intacct). Each company can have
  multiple connections.

  ## Connection Statuses

  | Status          | Description                                                   |
  |-----------------|---------------------------------------------------------------|
  | `Linked`        | Active, authorized connection. Data syncs can run.            |
  | `Deauthorized`  | User revoked access. Must re-link to resume syncing.          |
  | `Unlinked`      | Connection was manually disconnected from the Codat side.     |
  | `PendingAuth`   | Authorization flow started but not yet completed.             |

  ## Re-authorization

  When a connection becomes `Deauthorized`, redirect the user through the
  Link flow again. Use `get_authorization_url/3` to get the redirect URL.
  Do **not** create a new company for re-linking — it may incur additional usage costs.

  ## Example

      {:ok, page} = Codat.Platform.Connections.list(client, "company-id")
      connections = page.results

      linked = Enum.filter(connections, &(&1["status"] == "Linked"))

  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  import Codat.API, only: [resolve_client: 1]

  @base_path "/companies/:company_id/connections"

  # ---------------------------------------------------------------------------
  # List
  # ---------------------------------------------------------------------------

  @doc """
  Lists all data connections for a company.

  ## Options

  - `:page`, `:page_size` — pagination
  - `:query` — filter by status, e.g. `"status=Linked"`

  ## Example

      {:ok, page} = Codat.Platform.Connections.list(client, "company-id")
      {:ok, page} = Codat.Platform.Connections.list("company-id", query: "status=Linked")

  """
  @spec list(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, company_id, opts) when is_binary(company_id) do
    path = build_path(company_id)
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, path,
           params: params,
           api_module: __MODULE__,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def list(company_id, opts, []) when is_binary(company_id) do
    list(resolve_client(opts), company_id, opts)
  end

  def list(company_id, [], []) when is_binary(company_id) do
    list(resolve_client([]), company_id, [])
  end

  # ---------------------------------------------------------------------------
  # Get
  # ---------------------------------------------------------------------------

  @doc """
  Fetches a single connection by company ID and connection ID.

  ## Example

      {:ok, conn} = Codat.Platform.Connections.get(client, "company-id", "conn-id")
      conn["status"]  # => "Linked"
      conn["integrationKey"]  # => "gbol"  (QuickBooks Online)

  """
  @spec get(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def get(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    path = "#{build_path(company_id)}/#{connection_id}"
    Codat.HTTP.Client.get(client.config, path, api_module: __MODULE__, operation: :get)
  end

  def get(company_id, connection_id, opts)
      when is_binary(company_id) and is_binary(connection_id) do
    get(resolve_client(opts), company_id, connection_id)
  end

  # ---------------------------------------------------------------------------
  # Create
  # ---------------------------------------------------------------------------

  @doc """
  Creates a new data connection for a company.

  ## Parameters

  - `platform_key` (**required**) — the integration key (e.g. `"gbol"` for QuickBooks Online).
    See [Codat integrations docs](https://docs.codat.io/integrations/accounting/overview)
    for all platform keys.

  ## Example

      {:ok, conn} = Codat.Platform.Connections.create(client, "company-id", "gbol")
      conn["status"]        # => "PendingAuth"
      conn["linkUrl"]       # => "https://link.codat.io/..."

  """
  @spec create(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def create(client_or_company_id, company_or_platform_key, platform_key_or_opts \\ [])

  def create(%Client{} = client, company_id, platform_key)
      when is_binary(company_id) and is_binary(platform_key) do
    path = build_path(company_id)

    Codat.HTTP.Client.post(client.config, path, %{platformKey: platform_key},
      api_module: __MODULE__,
      operation: :create
    )
  end

  def create(company_id, platform_key, opts)
      when is_binary(company_id) and is_binary(platform_key) do
    create(resolve_client(opts), company_id, platform_key)
  end

  # ---------------------------------------------------------------------------
  # Delete / Unlink
  # ---------------------------------------------------------------------------

  @doc """
  Deletes a data connection, removing it and all synced data.

  Use `unlink/3` instead if you want to preserve synced data but stop future syncs.

  """
  @spec delete(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, nil} | {:error, Error.t()}
  def delete(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def delete(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    path = "#{build_path(company_id)}/#{connection_id}"
    Codat.HTTP.Client.delete(client.config, path, api_module: __MODULE__, operation: :delete)
  end

  def delete(company_id, connection_id, opts)
      when is_binary(company_id) and is_binary(connection_id) do
    delete(resolve_client(opts), company_id, connection_id)
  end

  @doc """
  Unlinks a connection without deleting it or its data.

  Sets the connection status to `Unlinked`. The company and its historical data
  are preserved. You can re-link by creating a new connection or redirecting
  the user through Link.

  ## Example

      {:ok, conn} = Codat.Platform.Connections.unlink(client, "company-id", "conn-id")
      conn["status"]  # => "Unlinked"

  """
  @spec unlink(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def unlink(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def unlink(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    path = "#{build_path(company_id)}/#{connection_id}"

    Codat.HTTP.Client.patch(client.config, path, %{status: "Unlinked"},
      api_module: __MODULE__,
      operation: :unlink
    )
  end

  def unlink(company_id, connection_id, opts)
      when is_binary(company_id) and is_binary(connection_id) do
    unlink(resolve_client(opts), company_id, connection_id)
  end

  # ---------------------------------------------------------------------------
  # Authorization URL
  # ---------------------------------------------------------------------------

  @doc """
  Returns the authorization URL for re-linking a deauthorized connection.

  ## Example

      {:ok, %{"url" => url}} =
        Codat.Platform.Connections.get_authorization_url(client, "company-id", "conn-id")

  """
  @spec get_authorization_url(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_authorization_url(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def get_authorization_url(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    path = "#{build_path(company_id)}/#{connection_id}/authorization"

    Codat.HTTP.Client.get(client.config, path,
      api_module: __MODULE__,
      operation: :get_authorization_url
    )
  end

  def get_authorization_url(company_id, connection_id, opts)
      when is_binary(company_id) and is_binary(connection_id) do
    get_authorization_url(resolve_client(opts), company_id, connection_id)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp build_path(company_id) do
    String.replace(@base_path, ":company_id", company_id)
  end
end
