defmodule Codat.BankFeeds.SourceAccounts do
  @moduledoc """
  Manage source bank accounts for bank feeds.

  Source accounts are the bank/credit card accounts in your application
  that you want to feed into a customer's accounting software.

  ## Lifecycle

  1. Create a bank feed connection via `Codat.Platform.Connections.create/3`
     with the appropriate Bank Feeds integration key
  2. Create source accounts here
  3. Ask the customer to map source accounts to their chart of accounts
     via `Codat.BankFeeds.AccountMapping`
  4. Push transactions via `Codat.BankFeeds.Transactions`

  ## Example

      {:ok, account} = Codat.BankFeeds.SourceAccounts.create(client, company_id, conn_id, %{
        accountName: "Business Checking",
        accountNumber: "12345678",
        accountType: "Checking",
        currency: "USD",
        balance: 10_000.00
      })

  """

  use Codat.API,
    base_path:
      "/companies/:company_id/connections/:connection_id/connectionInfo/bankFeedAccounts",
    list_path:
      "/companies/:company_id/connections/:connection_id/connectionInfo/bankFeedAccounts",
    data_type: "bankFeedAccounts",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1, build_path: 2]

  @doc """
  Updates multiple source accounts in a single request.

  ## Example

      {:ok, accounts} = Codat.BankFeeds.SourceAccounts.update_batch(
        client, company_id, conn_id,
        [%{id: "acc-1", balance: 12_500.00}, %{id: "acc-2", balance: 500.00}]
      )

  """
  @spec update_batch(Client.t() | String.t(), String.t(), String.t() | list(), list() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def update_batch(
        client_or_company_id,
        company_or_conn_id,
        conn_or_accounts,
        accounts_or_opts \\ []
      )

  def update_batch(%Client{} = client, company_id, connection_id, accounts)
      when is_binary(company_id) and is_binary(connection_id) and is_list(accounts) do
    path =
      build_path(
        "/companies/:company_id/connections/:connection_id/connectionInfo/bankFeedAccounts",
        company_id: company_id,
        connection_id: connection_id
      )

    Codat.HTTP.Client.put(client.config, path, accounts,
      api_module: __MODULE__,
      operation: :update_batch
    )
  end

  def update_batch(company_id, connection_id, accounts, opts)
      when is_binary(company_id) and is_binary(connection_id) and is_list(accounts) do
    update_batch(resolve_client(opts), company_id, connection_id, accounts)
  end
end

defmodule Codat.BankFeeds.Transactions do
  @moduledoc """
  Push bank transactions into a customer's accounting software.

  Transactions must be pushed for a mapped source account
  (see `Codat.BankFeeds.AccountMapping`).

  ## Example

      {:ok, push_op} = Codat.BankFeeds.Transactions.create(
        client, company_id, conn_id,
        %{
          accountId: "source-account-id",
          transactions: [
            %{
              id: "txn-001",
              date: "2024-01-15",
              description: "Stripe payment",
              amount: 1500.00,
              balance: 11_500.00
            }
          ]
        }
      )

  """

  use Codat.API,
    base_path:
      "/companies/:company_id/connections/:connection_id/push/bankAccounts/:account_id/bankTransactions",
    list_path:
      "/companies/:company_id/connections/:connection_id/data/bankFeedAccounts/:account_id/bankTransactions",
    data_type: "bankTransactions",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end

defmodule Codat.BankFeeds.AccountMapping do
  @moduledoc """
  Retrieve and configure the mapping between source accounts and
  the customer's chart of accounts.

  Customers must map their bank feed source accounts to existing GL accounts
  (or create new ones) in their accounting software before transactions can flow.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1, build_path: 2]

  @base "/companies/:company_id/connections/:connection_id/data/bankFeedAccounts/:account_id"

  @doc """
  Returns the mapping options for a source account (available target GL accounts).

  ## Example

      {:ok, mapping} = Codat.BankFeeds.AccountMapping.get_options(
        client, company_id, conn_id, source_account_id
      )

  """
  @spec get_options(Client.t() | String.t(), String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_options(
        client_or_company_id,
        company_or_conn_id,
        conn_or_account_id,
        account_or_opts \\ []
      )

  def get_options(%Client{} = client, company_id, connection_id, account_id)
      when is_binary(company_id) and is_binary(connection_id) and is_binary(account_id) do
    path =
      build_path(@base <> "/mapping",
        company_id: company_id,
        connection_id: connection_id,
        account_id: account_id
      )

    Codat.HTTP.Client.get(client.config, path, api_module: __MODULE__, operation: :get_options)
  end

  def get_options(company_id, connection_id, account_id, opts) do
    get_options(resolve_client(opts), company_id, connection_id, account_id)
  end

  @doc """
  Sets the mapping for a source account to a target GL account.

  ## Parameters

  - `target_account_id` — ID of the existing GL account to map to
  - `feed_start_date` — ISO8601 date from which to start feeding transactions

  ## Example

      {:ok, _} = Codat.BankFeeds.AccountMapping.set(
        client, company_id, conn_id, source_account_id,
        %{targetAccountId: "gl-account-id", feedStartDate: "2024-01-01"}
      )

  """
  @spec set(Client.t() | String.t(), String.t(), String.t(), String.t(), map() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def set(
        client_or_company_id,
        company_or_conn_id,
        conn_or_account_id,
        account_or_body,
        body_or_opts \\ %{}
      )

  def set(%Client{} = client, company_id, connection_id, account_id, body)
      when is_binary(company_id) and is_binary(connection_id) and is_binary(account_id) and
             is_map(body) do
    path =
      build_path(@base <> "/mapping",
        company_id: company_id,
        connection_id: connection_id,
        account_id: account_id
      )

    Codat.HTTP.Client.post(client.config, path, body, api_module: __MODULE__, operation: :set)
  end

  def set(company_id, connection_id, account_id, body, opts) when is_map(body) do
    set(resolve_client(opts), company_id, connection_id, account_id, body)
  end
end

defmodule Codat.BankFeeds.Connections do
  @moduledoc """
  Manage bank feed data connections.

  Bank feed connections require fetching a short-lived token that your front-end
  uses to render the account authorization UI.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns bank feed connection information including the authorization URL.

  ## Example

      {:ok, info} = Codat.BankFeeds.Connections.get_info(client, company_id, conn_id)
      info["linkUrl"]  # => "https://link.codat.io/..."

  """
  @spec get_info(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_info(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def get_info(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/connections/#{connection_id}/connectionInfo/bankFeedAccounts",
      api_module: __MODULE__,
      operation: :get_info
    )
  end

  def get_info(company_id, connection_id, opts) do
    get_info(resolve_client(opts), company_id, connection_id)
  end
end
