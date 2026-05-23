defmodule Codat.Accounting.BankAccounts do
  @moduledoc "Read and write bank accounts connected to the accounting platform."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/bankAccounts",
    list_path: "/companies/:company_id/data/bankAccounts",
    data_type: "bankAccounts",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end

defmodule Codat.Accounting.BankTransactions do
  @moduledoc "Read and write bank account transactions."

  use Codat.API,
    base_path:
      "/companies/:company_id/connections/:connection_id/push/bankAccounts/:account_id/bankTransactions",
    list_path: "/companies/:company_id/data/bankAccounts/:account_id/bankTransactions",
    data_type: "bankTransactions",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end

defmodule Codat.Accounting.Payments do
  @moduledoc "Read and write customer payments (receipts against invoices)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/payments",
    list_path: "/companies/:company_id/data/payments",
    data_type: "payments",
    supports: [:list, :get, :create, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.CreditNotes do
  @moduledoc "Read and write customer credit notes (negative invoices)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/creditNotes",
    list_path: "/companies/:company_id/data/creditNotes",
    data_type: "creditNotes",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]
end

defmodule Codat.Accounting.BillPayments do
  @moduledoc "Read and write payments against supplier bills."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/billPayments",
    list_path: "/companies/:company_id/data/billPayments",
    data_type: "billPayments",
    supports: [:list, :get, :create, :delete, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.BillCreditNotes do
  @moduledoc "Read and write supplier credit notes (negative bills)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/billCreditNotes",
    list_path: "/companies/:company_id/data/billCreditNotes",
    data_type: "billCreditNotes",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]
end

defmodule Codat.Accounting.JournalEntries do
  @moduledoc "Read and write general ledger journal entries."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/journalEntries",
    list_path: "/companies/:company_id/data/journalEntries",
    data_type: "journalEntries",
    supports: [:list, :get, :create, :delete, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.Journals do
  @moduledoc "Read accounting journals (ledger books)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/journals",
    list_path: "/companies/:company_id/data/journals",
    data_type: "journals",
    supports: [:list, :get, :create, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.Items do
  @moduledoc "Read and write inventory items and products."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/items",
    list_path: "/companies/:company_id/data/items",
    data_type: "items",
    supports: [:list, :get, :create, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.PurchaseOrders do
  @moduledoc "Read and write purchase orders (POs to suppliers)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/purchaseOrders",
    list_path: "/companies/:company_id/data/purchaseOrders",
    data_type: "purchaseOrders",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]
end

defmodule Codat.Accounting.Transfers do
  @moduledoc "Read and write transfers between bank accounts."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/transfers",
    list_path: "/companies/:company_id/data/transfers",
    data_type: "transfers",
    supports: [:list, :get, :create, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.DirectCosts do
  @moduledoc "Read and write direct cost transactions (expenses not associated with a bill)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/directCosts",
    list_path: "/companies/:company_id/data/directCosts",
    data_type: "directCosts",
    supports: [:list, :get, :create, :delete, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.DirectIncomes do
  @moduledoc "Read and write direct income transactions (income not associated with an invoice)."

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/directIncomes",
    list_path: "/companies/:company_id/data/directIncomes",
    data_type: "directIncomes",
    supports: [:list, :get, :create, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.Accounting.TaxRates do
  @moduledoc "Read tax rates from the accounting platform."

  use Codat.API,
    base_path: "/companies/:company_id/data/taxRates",
    list_path: "/companies/:company_id/data/taxRates",
    data_type: "taxRates",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Accounting.TrackingCategories do
  @moduledoc "Read tracking categories (departments, projects, cost centers)."

  use Codat.API,
    base_path: "/companies/:company_id/data/trackingCategories",
    list_path: "/companies/:company_id/data/trackingCategories",
    data_type: "trackingCategories",
    supports: [:list, :get, :stream, :fetch_all]
end

defmodule Codat.Accounting.CompanyInfo do
  @moduledoc "Read company information from the accounting platform."

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Fetches company info from the accounting platform.

  ## Example

      {:ok, info} = Codat.Accounting.CompanyInfo.get(client, "company-id")
      info["companyName"]  # => "Acme Corp"
      info["baseCurrency"] # => "GBP"

  """
  @spec get(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, id_or_opts \\ [])

  def get(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/data/info",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts) when is_binary(company_id) do
    get(resolve_client(opts), company_id)
  end

  @doc """
  Queues a refresh of company info.
  """
  @spec refresh(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def refresh(client_or_company_id, id_or_opts \\ [])

  def refresh(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.post(client.config, "/companies/#{company_id}/data/info", %{},
      api_module: __MODULE__,
      operation: :refresh
    )
  end

  def refresh(company_id, opts) when is_binary(company_id) do
    refresh(resolve_client(opts), company_id)
  end
end

defmodule Codat.Accounting.BalanceSheet do
  @moduledoc "Read balance sheet financial statements."

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the balance sheet for a company.

  ## Options

  - `:period_length` — length of each reporting period in months (default: 1)
  - `:periods_to_compare` — number of periods to return (default: 12)
  - `:start_month` — ISO8601 month string (e.g. `"2024-01"`)

  """
  @spec get(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def get(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = [
      periodLength: Keyword.get(opts, :period_length, 1),
      periodsToCompare: Keyword.get(opts, :periods_to_compare, 12),
      startMonth: Keyword.get(opts, :start_month)
    ]

    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/financials/balanceSheet",
      params: params,
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts, []) when is_binary(company_id) do
    get(resolve_client(opts), company_id, opts)
  end

  def get(company_id, [], []) when is_binary(company_id) do
    get(resolve_client([]), company_id, [])
  end
end

defmodule Codat.Accounting.ProfitAndLoss do
  @moduledoc "Read profit and loss (income statement) financial statements."

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the profit and loss statement for a company.

  ## Options

  - `:period_length` — length of each reporting period in months (default: 1)
  - `:periods_to_compare` — number of periods to return (default: 12)
  - `:start_month` — ISO8601 month string (e.g. `"2024-01"`)

  """
  @spec get(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def get(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = [
      periodLength: Keyword.get(opts, :period_length, 1),
      periodsToCompare: Keyword.get(opts, :periods_to_compare, 12),
      startMonth: Keyword.get(opts, :start_month)
    ]

    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/financials/profitAndLoss",
      params: params,
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts, []) when is_binary(company_id) do
    get(resolve_client(opts), company_id, opts)
  end

  def get(company_id, [], []) when is_binary(company_id) do
    get(resolve_client([]), company_id, [])
  end
end

defmodule Codat.Accounting.CashFlowStatement do
  @moduledoc "Read cash flow statement financial reports."

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the cash flow statement for a company.

  ## Options

  - `:period_length` — length of each period in months (default: 1)
  - `:periods_to_compare` — number of periods (default: 12)
  - `:start_month` — ISO8601 month string

  """
  @spec get(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def get(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = [
      periodLength: Keyword.get(opts, :period_length, 1),
      periodsToCompare: Keyword.get(opts, :periods_to_compare, 12),
      startMonth: Keyword.get(opts, :start_month)
    ]

    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/financials/cashFlowStatement",
      params: params,
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts, []) when is_binary(company_id) do
    get(resolve_client(opts), company_id, opts)
  end

  def get(company_id, [], []) when is_binary(company_id) do
    get(resolve_client([]), company_id, [])
  end
end
