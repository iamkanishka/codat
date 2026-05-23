defmodule Codat.Accounting.Invoices do
  @moduledoc """
  Read and write accounting invoices (sales invoices / accounts receivable).

  ## Supported Operations

  | Operation          | Description                                    |
  |--------------------|------------------------------------------------|
  | `list/2,3`         | Paginated list of invoices                     |
  | `get/3,4`          | Single invoice by ID                           |
  | `create/4,5`       | Create a new invoice (async)                   |
  | `update/5,6`       | Update an existing invoice (async)             |
  | `delete/3,4`       | Delete an invoice (async, not all integrations)|
  | `get_create_model` | Get required fields for create                 |
  | `get_update_model` | Get required fields for update                 |
  | `stream/2,3`       | Lazy stream of all invoices                    |
  | `fetch_all/2,3`    | All invoices as a list (concurrent paging)     |
  | `get_attachments`  | List attachments for an invoice                |
  | `upload_attachment`| Upload a PDF/image attachment                  |

  ## Example

      # List open invoices
      {:ok, page} = Codat.Accounting.Invoices.list(client, "company-id",
        query: "status=Open",
        order_by: "-issueDate"
      )

      # Stream all invoices without loading all into memory
      Codat.Accounting.Invoices.stream(client, "company-id")
      |> Stream.filter(&(&1["amountDue"] > 0))
      |> Enum.take(10)

      # Create an invoice (async)
      {:ok, push_op} = Codat.Accounting.Invoices.create(
        client, "company-id", "connection-id",
        %{
          issueDate: "2024-01-15",
          dueDate: "2024-02-15",
          customerRef: %{id: "customer-id"},
          lineItems: [%{description: "Consulting", quantity: 1, unitAmount: 1000}]
        }
      )
      # Poll or await webhook for completion
      {:ok, done} = Codat.Platform.PushOperations.poll_until_done(
        client, "company-id", push_op["pushOperationKey"]
      )

  """

  use Codat.API,
    base_path: "/companies/:company_id/connections/:connection_id/push/invoices",
    list_path: "/companies/:company_id/data/invoices",
    data_type: "invoices",
    supports: [
      :list,
      :get,
      :create,
      :update,
      :delete,
      :get_create_model,
      :get_update_model,
      :stream,
      :fetch_all
    ]

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Lists attachments for an invoice.

  ## Example

      {:ok, attachments} = Codat.Accounting.Invoices.get_attachments(
        client, "company-id", "invoice-id"
      )

  """
  @spec get_attachments(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_attachments(client_or_company_id, company_or_invoice_id, invoice_or_opts \\ [])

  def get_attachments(%Client{} = client, company_id, invoice_id)
      when is_binary(company_id) and is_binary(invoice_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/invoices/#{invoice_id}/attachments",
      api_module: __MODULE__,
      operation: :get_attachments
    )
  end

  def get_attachments(company_id, invoice_id, opts)
      when is_binary(company_id) and is_binary(invoice_id) do
    get_attachments(resolve_client(opts), company_id, invoice_id)
  end

  @doc """
  Downloads a specific attachment for an invoice.
  """
  @spec download_attachment(
          Client.t() | String.t(),
          String.t(),
          String.t(),
          String.t() | keyword()
        ) ::
          {:ok, binary() | map() | list() | nil} | {:error, Error.t()}
  def download_attachment(
        client_or_company_id,
        company_or_invoice_id,
        invoice_or_attachment_id,
        attachment_or_opts \\ []
      )

  def download_attachment(%Client{} = client, company_id, invoice_id, attachment_id)
      when is_binary(company_id) and is_binary(invoice_id) and is_binary(attachment_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/invoices/#{invoice_id}/attachments/#{attachment_id}/download",
      api_module: __MODULE__,
      operation: :download_attachment,
      headers: [{"accept", "application/octet-stream"}]
    )
  end

  def download_attachment(company_id, invoice_id, attachment_id, opts)
      when is_binary(company_id) and is_binary(invoice_id) and is_binary(attachment_id) do
    download_attachment(resolve_client(opts), company_id, invoice_id, attachment_id)
  end
end
