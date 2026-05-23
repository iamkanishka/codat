defmodule Codat.Lending.AccountsReceivable do
  @moduledoc """
  Lending-enhanced accounts receivable data.

  Provides enriched AR data for credit decisioning — aged receivables,
  customer concentration, payment behavior, and more.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/lending/companies/:company_id/data/accountsReceivable"

  @doc "Returns enhanced invoices for a company (lending-enriched)."
  @spec invoices(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def invoices(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def invoices(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Codat.Pagination.to_params(opts)
    path = String.replace(@base <> "/invoices", ":company_id", company_id)

    Codat.HTTP.Client.get(client.config, path,
      params: params,
      api_module: __MODULE__,
      operation: :invoices
    )
  end

  def invoices(company_id, opts, []) when is_binary(company_id) do
    invoices(resolve_client(opts), company_id, opts)
  end

  def invoices(company_id, [], []) when is_binary(company_id) do
    invoices(resolve_client([]), company_id, [])
  end

  @doc "Returns enhanced customers."
  @spec customers(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def customers(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def customers(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Codat.Pagination.to_params(opts)
    path = String.replace(@base <> "/customers", ":company_id", company_id)

    Codat.HTTP.Client.get(client.config, path,
      params: params,
      api_module: __MODULE__,
      operation: :customers
    )
  end

  def customers(company_id, opts, []) when is_binary(company_id),
    do: customers(resolve_client(opts), company_id, opts)

  def customers(company_id, [], []) when is_binary(company_id),
    do: customers(resolve_client([]), company_id, [])

  @doc "Returns enhanced payments (receipts)."
  @spec payments(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def payments(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def payments(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Codat.Pagination.to_params(opts)
    path = String.replace(@base <> "/payments", ":company_id", company_id)

    Codat.HTTP.Client.get(client.config, path,
      params: params,
      api_module: __MODULE__,
      operation: :payments
    )
  end

  def payments(company_id, opts, []) when is_binary(company_id),
    do: payments(resolve_client(opts), company_id, opts)

  def payments(company_id, [], []) when is_binary(company_id),
    do: payments(resolve_client([]), company_id, [])

  @doc "Returns customer credit notes."
  @spec credit_notes(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def credit_notes(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def credit_notes(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Codat.Pagination.to_params(opts)
    path = String.replace(@base <> "/creditNotes", ":company_id", company_id)

    Codat.HTTP.Client.get(client.config, path,
      params: params,
      api_module: __MODULE__,
      operation: :credit_notes
    )
  end

  def credit_notes(company_id, opts, []) when is_binary(company_id),
    do: credit_notes(resolve_client(opts), company_id, opts)

  def credit_notes(company_id, [], []) when is_binary(company_id),
    do: credit_notes(resolve_client([]), company_id, [])
end

defmodule Codat.Lending.AccountsPayable do
  @moduledoc """
  Lending-enhanced accounts payable data.

  Provides enriched AP data — outstanding bills, supplier concentration,
  payment terms analysis, and cash flow projections.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/lending/companies/:company_id/data/accountsPayable"

  defp base_path(company_id, suffix),
    do: String.replace(@base <> suffix, ":company_id", company_id)

  @doc "Returns enhanced bills."
  @spec bills(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def bills(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def bills(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/bills"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :bills
    )
  end

  def bills(company_id, opts, []) when is_binary(company_id),
    do: bills(resolve_client(opts), company_id, opts)

  def bills(company_id, [], []) when is_binary(company_id),
    do: bills(resolve_client([]), company_id, [])

  @doc "Returns enhanced suppliers."
  @spec suppliers(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def suppliers(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def suppliers(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/suppliers"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :suppliers
    )
  end

  def suppliers(company_id, opts, []) when is_binary(company_id),
    do: suppliers(resolve_client(opts), company_id, opts)

  def suppliers(company_id, [], []) when is_binary(company_id),
    do: suppliers(resolve_client([]), company_id, [])

  @doc "Returns supplier bill payments."
  @spec bill_payments(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def bill_payments(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def bill_payments(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/billPayments"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :bill_payments
    )
  end

  def bill_payments(company_id, opts, []) when is_binary(company_id),
    do: bill_payments(resolve_client(opts), company_id, opts)

  def bill_payments(company_id, [], []) when is_binary(company_id),
    do: bill_payments(resolve_client([]), company_id, [])
end

defmodule Codat.Lending.Banking do
  @moduledoc """
  Lending-enhanced banking (bank transactions) data.

  Provides categorized and enriched bank transactions for cash flow analysis,
  income verification, and expense categorization.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/lending/companies/:company_id/data/banking"

  defp base_path(company_id, suffix),
    do: String.replace(@base <> suffix, ":company_id", company_id)

  @doc "Returns enhanced bank accounts."
  @spec accounts(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def accounts(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def accounts(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/accounts"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :accounts
    )
  end

  def accounts(company_id, opts, []) when is_binary(company_id),
    do: accounts(resolve_client(opts), company_id, opts)

  def accounts(company_id, [], []) when is_binary(company_id),
    do: accounts(resolve_client([]), company_id, [])

  @doc "Returns enhanced (categorized) bank transactions."
  @spec transactions(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def transactions(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def transactions(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/transactions"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :transactions
    )
  end

  def transactions(company_id, opts, []) when is_binary(company_id),
    do: transactions(resolve_client(opts), company_id, opts)

  def transactions(company_id, [], []) when is_binary(company_id),
    do: transactions(resolve_client([]), company_id, [])

  @doc "Returns categorized bank transaction totals."
  @spec transaction_categories(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def transaction_categories(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def transaction_categories(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/transactionCategories"),
      params: Codat.Pagination.to_params(opts),
      api_module: __MODULE__,
      operation: :transaction_categories
    )
  end

  def transaction_categories(company_id, opts, []) when is_binary(company_id),
    do: transaction_categories(resolve_client(opts), company_id, opts)

  def transaction_categories(company_id, [], []) when is_binary(company_id),
    do: transaction_categories(resolve_client([]), company_id, [])
end

defmodule Codat.Lending.FinancialStatements do
  @moduledoc """
  Access enhanced financial statement data through the Lending API.

  Returns standardized, normalized financial statements suitable for
  automated underwriting and credit analysis.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/lending/companies/:company_id/data/financials"

  defp base_path(company_id, suffix),
    do: String.replace(@base <> suffix, ":company_id", company_id)

  defp period_params(opts) do
    Enum.reject(
      [
        periodLength: Keyword.get(opts, :period_length, 1),
        periodsToCompare: Keyword.get(opts, :periods_to_compare, 12),
        startMonth: Keyword.get(opts, :start_month)
      ],
      fn {_key, v} -> is_nil(v) end
    )
  end

  @doc "Returns enhanced balance sheet."
  @spec balance_sheet(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def balance_sheet(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def balance_sheet(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/balanceSheet"),
      params: period_params(opts),
      api_module: __MODULE__,
      operation: :balance_sheet
    )
  end

  def balance_sheet(company_id, opts, []) when is_binary(company_id),
    do: balance_sheet(resolve_client(opts), company_id, opts)

  def balance_sheet(company_id, [], []) when is_binary(company_id),
    do: balance_sheet(resolve_client([]), company_id, [])

  @doc "Returns enhanced profit and loss statement."
  @spec profit_and_loss(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def profit_and_loss(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def profit_and_loss(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/profitAndLoss"),
      params: period_params(opts),
      api_module: __MODULE__,
      operation: :profit_and_loss
    )
  end

  def profit_and_loss(company_id, opts, []) when is_binary(company_id),
    do: profit_and_loss(resolve_client(opts), company_id, opts)

  def profit_and_loss(company_id, [], []) when is_binary(company_id),
    do: profit_and_loss(resolve_client([]), company_id, [])

  @doc "Returns enhanced cash flow statement."
  @spec cash_flow_statement(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def cash_flow_statement(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def cash_flow_statement(%Client{} = client, company_id, opts) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/cashFlowStatement"),
      params: period_params(opts),
      api_module: __MODULE__,
      operation: :cash_flow_statement
    )
  end

  def cash_flow_statement(company_id, opts, []) when is_binary(company_id),
    do: cash_flow_statement(resolve_client(opts), company_id, opts)

  def cash_flow_statement(company_id, [], []) when is_binary(company_id),
    do: cash_flow_statement(resolve_client([]), company_id, [])
end

defmodule Codat.Lending.DataIntegrity do
  @moduledoc """
  Data integrity checks — cross-reference accounting and banking data.

  Codat's data integrity feature cross-references records from accounting and
  banking sources to identify discrepancies (e.g., unmatched transactions).
  Use this to assess the reliability of financial data before making credit decisions.

  ## Statuses

  | Status       | Meaning                                                      |
  |--------------|--------------------------------------------------------------|
  | `Matched`    | Record found in both accounting and banking sources          |
  | `Unmatched`  | Record found in only one source                             |
  | `Partial`    | Record found in both sources but with discrepancies          |
  | `DoesNotExist` | Record in accounting but not in banking (or vice versa)   |

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/lending/companies/:company_id/dataIntegrity"

  defp base_path(company_id, suffix),
    do: String.replace(@base <> suffix, ":company_id", company_id)

  @doc """
  Returns the data integrity status summary for a company.

  ## Example

      {:ok, status} = Codat.Lending.DataIntegrity.status(client, company_id)
      status["invoices"]["statusInfo"]["currentStatus"]  # => "Complete"

  """
  @spec status(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def status(client_or_company_id, id_or_opts \\ [])

  def status(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/status"),
      api_module: __MODULE__,
      operation: :status
    )
  end

  def status(company_id, opts) when is_binary(company_id) do
    status(resolve_client(opts), company_id)
  end

  @doc """
  Returns data integrity summaries for a specific data type.

  ## Parameters

  - `data_type` — e.g., `"invoices"`, `"bankTransactions"`

  ## Example

      {:ok, summary} = Codat.Lending.DataIntegrity.summaries(client, company_id, "invoices")

  """
  @spec summaries(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def summaries(client_or_company_id, company_or_data_type, data_type_or_opts \\ [])

  def summaries(%Client{} = client, company_id, data_type)
      when is_binary(company_id) and is_binary(data_type) do
    Codat.HTTP.Client.get(client.config, base_path(company_id, "/summaries/#{data_type}"),
      api_module: __MODULE__,
      operation: :summaries
    )
  end

  def summaries(company_id, data_type, opts)
      when is_binary(company_id) and is_binary(data_type) do
    summaries(resolve_client(opts), company_id, data_type)
  end

  @doc """
  Returns detailed data integrity records for a specific data type and match status.

  ## Options

  - `:query` — filter by match status, e.g. `"status=Unmatched"`
  - `:page`, `:page_size` — pagination

  ## Example

      {:ok, page} = Codat.Lending.DataIntegrity.details(
        client, company_id, "invoices", query: "status=Unmatched"
      )

  """
  @spec details(Client.t() | String.t(), String.t(), String.t() | keyword(), keyword()) ::
          {:ok, Codat.Pagination.t()} | {:error, Error.t()}
  def details(client_or_company_id, company_or_data_type, data_type_or_opts \\ [], opts \\ [])

  def details(%Client{} = client, company_id, data_type, opts)
      when is_binary(company_id) and is_binary(data_type) do
    params = Codat.Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, base_path(company_id, "/details/#{data_type}"),
           params: params,
           api_module: __MODULE__,
           operation: :details
         ) do
      {:ok, body} when is_map(body) -> {:ok, Codat.Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def details(company_id, data_type, opts, [])
      when is_binary(company_id) and is_binary(data_type) do
    details(resolve_client(opts), company_id, data_type, opts)
  end

  def details(company_id, data_type, [], [])
      when is_binary(company_id) and is_binary(data_type) do
    details(resolve_client([]), company_id, data_type, [])
  end
end

defmodule Codat.Lending.ExcelReports do
  @moduledoc """
  Generate and download Excel-based lending reports.

  Codat can generate rich Excel workbooks with financial analysis,
  data integrity reports, and audit trails — useful for loan underwriting workflows.

  ## Report Types

  - `"audit"` — Audit report with data integrity and transaction details
  - `"enhancedInvoices"` — Enhanced accounts receivable analysis
  - `"enhancedCashFlowTransactions"` — Detailed cash flow with banking data

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Requests generation of an Excel report. This is asynchronous — poll `status/3` to check progress.

  ## Example

      {:ok, _} = Codat.Lending.ExcelReports.generate(client, company_id, "audit")

  """
  @spec generate(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def generate(client_or_company_id, company_or_report_type, report_type_or_opts \\ [])

  def generate(%Client{} = client, company_id, report_type)
      when is_binary(company_id) and is_binary(report_type) do
    Codat.HTTP.Client.post(
      client.config,
      "/lending/companies/#{company_id}/excel/#{report_type}",
      %{},
      api_module: __MODULE__,
      operation: :generate
    )
  end

  def generate(company_id, report_type, opts) do
    generate(resolve_client(opts), company_id, report_type)
  end

  @doc """
  Checks the status of a pending Excel report generation.

  ## Example

      {:ok, status} = Codat.Lending.ExcelReports.status(client, company_id, "audit")
      status["status"]  # => "complete" | "generating"

  """
  @spec status(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def status(client_or_company_id, company_or_report_type, report_type_or_opts \\ [])

  def status(%Client{} = client, company_id, report_type)
      when is_binary(company_id) and is_binary(report_type) do
    Codat.HTTP.Client.get(
      client.config,
      "/lending/companies/#{company_id}/excel/#{report_type}",
      api_module: __MODULE__,
      operation: :status
    )
  end

  def status(company_id, report_type, opts) do
    status(resolve_client(opts), company_id, report_type)
  end

  @doc """
  Downloads a generated Excel report as binary.

  ## Example

      {:ok, bytes} = Codat.Lending.ExcelReports.download(client, company_id, "audit")
      File.write!("audit-report.xlsx", bytes)

  """
  @spec download(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, binary() | map() | list() | nil} | {:error, Error.t()}
  def download(client_or_company_id, company_or_report_type, report_type_or_opts \\ [])

  def download(%Client{} = client, company_id, report_type)
      when is_binary(company_id) and is_binary(report_type) do
    Codat.HTTP.Client.get(
      client.config,
      "/lending/companies/#{company_id}/excel/#{report_type}/download",
      api_module: __MODULE__,
      operation: :download,
      headers: [{"accept", "application/octet-stream"}]
    )
  end

  def download(company_id, report_type, opts) do
    download(resolve_client(opts), company_id, report_type)
  end
end

defmodule Codat.Lending.CompanyInfo do
  @moduledoc "Access company information via the Lending API."

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc "Returns company info enriched with lending-specific attributes."
  @spec get(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, id_or_opts \\ [])

  def get(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/lending/companies/#{company_id}/data/companyInfo",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, opts) when is_binary(company_id) do
    get(resolve_client(opts), company_id)
  end
end
