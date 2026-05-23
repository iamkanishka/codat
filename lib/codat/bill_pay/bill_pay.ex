defmodule Codat.BillPay.Bills do
  @moduledoc """
  Read supplier bills through the Bill Pay API.

  The Bill Pay API enables your customers to manage and pay their suppliers
  from within your application. Bills represent outstanding payments owed to suppliers.

  ## Example

      {:ok, page} = Codat.BillPay.Bills.list(client, company_id,
        query: "status=Open",
        order_by: "-dueDate"
      )

      # Get a specific bill with full details
      {:ok, bill} = Codat.BillPay.Bills.get(client, company_id, bill_id)
      bill["dueDate"]         # => "2024-02-01"
      bill["amountDue"]       # => 5000.00
      bill["supplierRef"]     # => %{"id" => "...", "supplierName" => "ACME Supplies"}

  """

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/bills",
    list_path: "/companies/:company_id/data/bills",
    data_type: "bills",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end

defmodule Codat.BillPay.Suppliers do
  @moduledoc "Read supplier information through the Bill Pay API."

  use Codat.API,
    base_path: "/companies/:company_id/data/suppliers",
    list_path: "/companies/:company_id/data/suppliers",
    data_type: "suppliers",
    list: true,
    get: true,
    create: true,
    get_create_model: true,
    stream: true,
    fetch_all: true
end

defmodule Codat.BillPay.Payments do
  @moduledoc """
  Create and track bill payments through the Bill Pay API.

  Payments are written to the customer's accounting platform, marking bills
  as (partially) paid and creating the corresponding payment record.

  ## Example

      # Create a bill payment
      {:ok, push_op} = Codat.BillPay.Payments.create(
        client, company_id, connection_id,
        %{
          date: "2024-01-20",
          supplierRef: %{id: "supplier-id"},
          lines: [
            %{
              amount: 5000.00,
              links: [
                %{type: "Bill", id: "bill-id", amount: -5000.00}
              ]
            }
          ],
          accountRef: %{id: "bank-account-id"}
        }
      )

      # Wait for confirmation
      {:ok, done} = Codat.Platform.PushOperations.poll_until_done(
        client, company_id, push_op["pushOperationKey"]
      )

  """

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/billPayments",
    list_path: "/companies/:company_id/data/billPayments",
    data_type: "billPayments",
    supports: [:list, :get, :create, :delete, :get_create_model, :stream, :fetch_all]
end

defmodule Codat.BillPay.Companies do
  @moduledoc """
  Manage companies specifically for the Bill Pay solution.

  Extends core company management with Bill Pay-specific operations,
  such as fetching mapping options for payment accounts.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the mapping options for a company — available bank accounts
  and payment methods that can be used to pay bills.

  ## Example

      {:ok, options} = Codat.BillPay.Companies.get_mapping_options(client, company_id)
      options["expenseProvider"]  # => %{"bankAccounts" => [...]}

  """
  @spec get_mapping_options(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_mapping_options(client_or_company_id, id_or_opts \\ [])

  def get_mapping_options(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/mappingOptions",
      api_module: __MODULE__,
      operation: :get_mapping_options
    )
  end

  def get_mapping_options(company_id, opts) when is_binary(company_id) do
    get_mapping_options(resolve_client(opts), company_id)
  end
end

defmodule Codat.BillPay.Connections do
  @moduledoc """
  Manage Bill Pay-specific data connections.

  Handles connection initialization and the authorization flow specific
  to the Bill Pay solution.
  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns the Bill Pay connection information for a company/connection pair.

  ## Example

      {:ok, info} = Codat.BillPay.Connections.get_info(client, company_id, conn_id)

  """
  @spec get_info(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_info(client_or_company_id, company_or_conn_id, conn_or_opts \\ [])

  def get_info(%Client{} = client, company_id, connection_id)
      when is_binary(company_id) and is_binary(connection_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/connections/#{connection_id}/info",
      api_module: __MODULE__,
      operation: :get_info
    )
  end

  def get_info(company_id, connection_id, opts) do
    get_info(resolve_client(opts), company_id, connection_id)
  end
end
