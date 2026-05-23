defmodule Codat.Platform.DataStatus do
  @moduledoc """
  Query and manage data sync status for a company's connections.

  Codat caches data pulled from integrations. This module lets you check
  the freshness of each data type and trigger on-demand refreshes.

  ## Sync Statuses

  | Status              | Meaning                                              |
  |---------------------|------------------------------------------------------|
  | `Complete`          | Last sync succeeded. Data is available.              |
  | `FetchError`        | Sync failed. Check the error message.                |
  | `NotSupported`      | This data type is not supported for the integration. |
  | `ProcessingQueued`  | A sync has been queued but not yet started.          |
  | `Processing`        | Sync is currently running.                           |
  | `ValidationError`   | Data failed Codat's validation step.                 |
  | `AuthError`         | Connection was deauthorized mid-sync.                |

  ## Example

      {:ok, statuses} = Codat.Platform.DataStatus.get(client, "company-id")

      invoices_status = statuses["invoices"]
      invoices_status["currentStatus"]   # => "Complete"
      invoices_status["lastSuccessfulSync"]  # => "2024-01-15T10:30:00Z"

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  # ---------------------------------------------------------------------------
  # Get all data statuses
  # ---------------------------------------------------------------------------

  @doc """
  Returns the sync status for all data types for a given company.

  Returns a map keyed by data type name (e.g. `"invoices"`, `"bills"`).

  ## Example

      {:ok, statuses} = Codat.Platform.DataStatus.get(client, "company-id")
      # => %{"invoices" => %{"currentStatus" => "Complete", ...}, ...}

  """
  @spec get(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, id_or_opts \\ [])

  def get(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/dataStatus",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts) when is_binary(company_id) do
    get(resolve_client(opts), company_id)
  end

  # ---------------------------------------------------------------------------
  # Get single data type status
  # ---------------------------------------------------------------------------

  @doc """
  Returns the sync status for a single data type.

  ## Example

      {:ok, status} = Codat.Platform.DataStatus.get_for_type(client, "company-id", "invoices")
      status["currentStatus"]       # => "Complete"
      status["lastSuccessfulSync"]  # => "2024-01-15T10:30:00Z"

  """
  @spec get_for_type(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_for_type(client_or_company_id, company_or_data_type, data_type_or_opts \\ [])

  def get_for_type(%Client{} = client, company_id, data_type)
      when is_binary(company_id) and is_binary(data_type) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/dataStatus/#{data_type}",
      api_module: __MODULE__,
      operation: :get_for_type
    )
  end

  def get_for_type(company_id, data_type, opts)
      when is_binary(company_id) and is_binary(data_type) do
    get_for_type(resolve_client(opts), company_id, data_type)
  end

  # ---------------------------------------------------------------------------
  # Refresh (queue a sync)
  # ---------------------------------------------------------------------------

  @doc """
  Queues an on-demand sync for all data types on a company.

  Returns immediately. Subscribe to the `data.sync.complete` webhook
  to be notified when each data type finishes syncing.

  ## Example

      {:ok, _} = Codat.Platform.DataStatus.refresh_all(client, "company-id")

  """
  @spec refresh_all(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def refresh_all(client_or_company_id, id_or_opts \\ [])

  def refresh_all(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.post(client.config, "/companies/#{company_id}/sync", %{},
      api_module: __MODULE__,
      operation: :refresh_all
    )
  end

  def refresh_all(company_id, opts) when is_binary(company_id) do
    refresh_all(resolve_client(opts), company_id)
  end

  @doc """
  Queues an on-demand sync for a specific data type on a company.

  ## Example

      {:ok, _} = Codat.Platform.DataStatus.refresh(client, "company-id", "invoices")

  """
  @spec refresh(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def refresh(client_or_company_id, company_or_data_type, data_type_or_opts \\ [])

  def refresh(%Client{} = client, company_id, data_type)
      when is_binary(company_id) and is_binary(data_type) do
    Codat.HTTP.Client.post(client.config, "/companies/#{company_id}/data/queue/#{data_type}", %{},
      api_module: __MODULE__,
      operation: :refresh
    )
  end

  def refresh(company_id, data_type, opts)
      when is_binary(company_id) and is_binary(data_type) do
    refresh(resolve_client(opts), company_id, data_type)
  end

  # ---------------------------------------------------------------------------
  # Pull operations history
  # ---------------------------------------------------------------------------

  @doc """
  Returns the history of pull operations (data syncs) for a company.

  ## Options

  - `:page`, `:page_size` — pagination
  - `:query` — filter operations

  ## Example

      {:ok, ops} = Codat.Platform.DataStatus.pull_operations(client, "company-id")

  """
  @spec pull_operations(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def pull_operations(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def pull_operations(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Codat.Pagination.to_params(opts)

    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/data/history",
      params: params,
      api_module: __MODULE__,
      operation: :pull_operations
    )
  end

  def pull_operations(company_id, opts, []) when is_binary(company_id) do
    pull_operations(resolve_client(opts), company_id, opts)
  end

  def pull_operations(company_id, [], []) when is_binary(company_id) do
    pull_operations(resolve_client([]), company_id, [])
  end

  # ---------------------------------------------------------------------------
  # Get single pull operation
  # ---------------------------------------------------------------------------

  @doc """
  Returns a single pull operation by its dataset ID.

  ## Example

      {:ok, op} = Codat.Platform.DataStatus.get_pull_operation(client, "company-id", "dataset-id")
      op["status"]  # => "Complete"

  """
  @spec get_pull_operation(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_pull_operation(client_or_company_id, company_or_dataset_id, dataset_or_opts \\ [])

  def get_pull_operation(%Client{} = client, company_id, dataset_id)
      when is_binary(company_id) and is_binary(dataset_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/history/#{dataset_id}",
      api_module: __MODULE__,
      operation: :get_pull_operation
    )
  end

  def get_pull_operation(company_id, dataset_id, opts)
      when is_binary(company_id) and is_binary(dataset_id) do
    get_pull_operation(resolve_client(opts), company_id, dataset_id)
  end
end
