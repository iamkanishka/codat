defmodule Codat.Expenses.Sync do
  @moduledoc """
  Manage expense sync sessions.

  The Expenses API works via a **sync session** model:
  1. `initialize/3` — create a sync to hold transactions
  2. Push expense transactions to the sync
  3. `complete/3` — finalize and write transactions to the accounting platform
  4. Receive `expenses.sync.successful` or `expenses.sync.failed` webhook

  ## Example

      # 1. Start a sync
      {:ok, sync} = Codat.Expenses.Sync.initialize(client, company_id, %{
        dataType: "expense"
      })
      sync_id = sync["id"]

      # 2. Push transactions into the sync
      {:ok, _} = Codat.Expenses.Transactions.create(client, company_id, sync_id, [%{...}])

      # 3. Complete the sync to write to the accounting platform
      {:ok, _} = Codat.Expenses.Sync.complete(client, company_id, sync_id)

  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  import Codat.API, only: [resolve_client: 1]

  @base "/companies/:company_id/syncs"

  defp base_path(company_id), do: String.replace(@base, ":company_id", company_id)

  @doc """
  Initializes a new expense sync session.

  ## Example

      {:ok, sync} = Codat.Expenses.Sync.initialize(client, company_id, %{
        dataType: "expense"
      })

  """
  @spec initialize(Client.t() | String.t(), String.t() | map(), map() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def initialize(client_or_company_id, company_or_body, body_or_opts \\ %{})

  def initialize(%Client{} = client, company_id, body)
      when is_binary(company_id) and is_map(body) do
    Codat.HTTP.Client.post(client.config, base_path(company_id), body,
      api_module: __MODULE__,
      operation: :initialize
    )
  end

  def initialize(company_id, body, opts) when is_binary(company_id) and is_map(body) do
    initialize(resolve_client(opts), company_id, body)
  end

  @doc """
  Lists all expense syncs for a company.
  """
  @spec list(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, base_path(company_id),
           params: params,
           api_module: __MODULE__,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def list(company_id, opts, []) when is_binary(company_id),
    do: list(resolve_client(opts), company_id, opts)

  def list(company_id, [], []) when is_binary(company_id),
    do: list(resolve_client([]), company_id, [])

  @doc "Returns a single sync by ID."
  @spec get(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_or_sync_id, sync_or_opts \\ [])

  def get(%Client{} = client, company_id, sync_id)
      when is_binary(company_id) and is_binary(sync_id) do
    Codat.HTTP.Client.get(client.config, "#{base_path(company_id)}/#{sync_id}",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, sync_id, opts) do
    get(resolve_client(opts), company_id, sync_id)
  end

  @doc """
  Completes (finalizes) an expense sync, triggering the write to the accounting platform.

  ## Example

      {:ok, _} = Codat.Expenses.Sync.complete(client, company_id, sync_id)

  """
  @spec complete(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def complete(client_or_company_id, company_or_sync_id, sync_or_opts \\ [])

  def complete(%Client{} = client, company_id, sync_id)
      when is_binary(company_id) and is_binary(sync_id) do
    Codat.HTTP.Client.post(client.config, "#{base_path(company_id)}/#{sync_id}/complete", %{},
      api_module: __MODULE__,
      operation: :complete
    )
  end

  def complete(company_id, sync_id, opts) do
    complete(resolve_client(opts), company_id, sync_id)
  end

  @doc "Returns the list of transaction updates from a sync."
  @spec get_transaction_updates(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_transaction_updates(client_or_company_id, company_or_sync_id, sync_or_opts \\ [])

  def get_transaction_updates(%Client{} = client, company_id, sync_id)
      when is_binary(company_id) and is_binary(sync_id) do
    Codat.HTTP.Client.get(client.config, "#{base_path(company_id)}/#{sync_id}/transactions",
      api_module: __MODULE__,
      operation: :get_transaction_updates
    )
  end

  def get_transaction_updates(company_id, sync_id, opts) do
    get_transaction_updates(resolve_client(opts), company_id, sync_id)
  end
end

defmodule Codat.Expenses.Transactions do
  @moduledoc """
  Push expense transactions into an active sync session.

  Transactions represent individual expense events (card purchases, ATM withdrawals,
  refunds) that will be reconciled into the customer's accounting software.

  ## Transaction Types

  - `"payment"` — a purchase/expense
  - `"refund"` — a refund of a previous expense
  - `"reward"` — a loyalty/cashback reward
  - `"chargeback"` — a disputed transaction
  - `"transferIn"` / `"transferOut"` — fund transfers
  - `"adjustmentIn"` / `"adjustmentOut"` — accounting adjustments

  ## Example

      {:ok, _} = Codat.Expenses.Transactions.create(
        client, company_id, sync_id,
        [
          %{
            id: "txn-001",
            type: "payment",
            issueDate: "2024-01-15T00:00:00Z",
            currency: "USD",
            currencyRate: 1.0,
            contactRef: %{id: "supplier-id", type: "Supplier"},
            lineItems: [
              %{
                accountRef: %{id: "account-id"},
                description: "Office supplies",
                netAmount: 99.99,
                taxAmount: 8.00,
                taxRateRef: %{id: "tax-rate-id"},
                trackingRefs: [%{id: "tracking-id", dataType: "trackingCategories"}]
              }
            ]
          }
        ]
      )

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Creates (pushes) expense transactions into a sync session.

  Accepts a list of transaction objects.

  ## Example

      {:ok, result} = Codat.Expenses.Transactions.create(
        client, company_id, sync_id, [transaction1, transaction2]
      )

  """
  @spec create(Client.t() | String.t(), String.t(), String.t() | list(), list() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def create(
        client_or_company_id,
        company_or_sync_id,
        sync_or_transactions,
        transactions_or_opts \\ []
      )

  def create(%Client{} = client, company_id, sync_id, transactions)
      when is_binary(company_id) and is_binary(sync_id) and is_list(transactions) do
    Codat.HTTP.Client.post(
      client.config,
      "/companies/#{company_id}/syncs/#{sync_id}/transactions",
      %{transactions: transactions},
      api_module: __MODULE__,
      operation: :create
    )
  end

  def create(company_id, sync_id, transactions, opts)
      when is_binary(company_id) and is_binary(sync_id) and is_list(transactions) do
    create(resolve_client(opts), company_id, sync_id, transactions)
  end

  @doc "Updates an existing transaction in a sync session."
  @spec update(
          Client.t() | String.t(),
          String.t(),
          String.t(),
          String.t() | map(),
          map() | keyword()
        ) ::
          {:ok, map()} | {:error, Error.t()}
  def update(
        client_or_company_id,
        company_or_sync_id,
        sync_or_txn_id,
        txn_or_body,
        body_or_opts \\ %{}
      )

  def update(%Client{} = client, company_id, sync_id, transaction_id, body)
      when is_binary(company_id) and is_binary(sync_id) and is_binary(transaction_id) and
             is_map(body) do
    Codat.HTTP.Client.put(
      client.config,
      "/companies/#{company_id}/syncs/#{sync_id}/transactions/#{transaction_id}",
      body,
      api_module: __MODULE__,
      operation: :update
    )
  end

  def update(company_id, sync_id, transaction_id, body, opts) when is_map(body) do
    update(resolve_client(opts), company_id, sync_id, transaction_id, body)
  end
end

defmodule Codat.Expenses.Accounts do
  @moduledoc "Read accounts available for expense mapping in the Expenses API."

  use Codat.API,
    base_path: "/companies/:company_id/data/accounts",
    list_path: "/companies/:company_id/data/accounts",
    data_type: "accounts",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Expenses.Customers do
  @moduledoc "Read customers for the Expenses API."

  use Codat.API,
    base_path: "/companies/:company_id/data/customers",
    list_path: "/companies/:company_id/data/customers",
    data_type: "customers",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Expenses.Suppliers do
  @moduledoc "Read suppliers for the Expenses API."

  use Codat.API,
    base_path: "/companies/:company_id/data/suppliers",
    list_path: "/companies/:company_id/data/suppliers",
    data_type: "suppliers",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Expenses.TaxRates do
  @moduledoc "Read tax rates for the Expenses API."

  use Codat.API,
    base_path: "/companies/:company_id/data/taxRates",
    list_path: "/companies/:company_id/data/taxRates",
    data_type: "taxRates",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Expenses.TrackingCategories do
  @moduledoc "Read tracking categories (departments, projects) for the Expenses API."

  use Codat.API,
    base_path: "/companies/:company_id/data/trackingCategories",
    list_path: "/companies/:company_id/data/trackingCategories",
    data_type: "trackingCategories",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Expenses.Mappings do
  @moduledoc """
  Manage expense mapping options.

  Mappings associate expense transactions with accounts, tax rates, and
  tracking categories in the customer's accounting software.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the mapping options available for a company.

  ## Example

      {:ok, options} = Codat.Expenses.Mappings.get_options(client, company_id)
      options["accounts"]  # => [%{"id" => "...", "name" => "..."}]
      options["taxRates"]  # => [...]

  """
  @spec get_options(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_options(client_or_company_id, id_or_opts \\ [])

  def get_options(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/mappingOptions/expenses",
      api_module: __MODULE__,
      operation: :get_options
    )
  end

  def get_options(company_id, opts) when is_binary(company_id) do
    get_options(resolve_client(opts), company_id)
  end
end
