defmodule Codat.Accounting.Attachments do
  @moduledoc """
  Upload and manage file attachments for accounting records.

  Supports attaching PDFs and images to invoices, bills, direct costs,
  direct incomes, transfers, purchase orders, credit notes, and bill credit notes.

  ## Example

      pdf_bytes = File.read!("invoice-backup.pdf")

      {:ok, _} = Codat.Accounting.Attachments.upload(
        client, company_id, connection_id,
        "invoices", invoice_id,
        pdf_bytes, "application/pdf",
        file_name: "invoice-backup.pdf"
      )
  """

  alias Codat.Client
  alias Codat.Error
  import Codat.API, only: [resolve_client: 1]

  @doc """
  Lists all attachments for a record.

  ## Example

      {:ok, result} = Codat.Accounting.Attachments.list(
        client, company_id, "invoices", invoice_id
      )
  """
  @spec list(Client.t() | String.t(), String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def list(
        client_or_company_id,
        company_or_data_type,
        data_type_or_record_id,
        record_or_opts \\ []
      )

  def list(%Client{} = client, company_id, data_type, record_id)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) do
    path = attachment_path(company_id, data_type, record_id)
    Codat.HTTP.Client.get(client.config, path, api_module: __MODULE__, operation: :list)
  end

  def list(company_id, data_type, record_id, opts)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) do
    list(resolve_client(opts), company_id, data_type, record_id)
  end

  @doc """
  Uploads a file attachment to a record.

  ## Parameters

  - `company_id` — Codat company ID
  - `connection_id` — data connection ID
  - `data_type` — e.g. `"invoices"`, `"bills"`, `"directCosts"`
  - `record_id` — the record to attach to
  - `file_data` — binary file contents
  - `content_type` — MIME type (e.g. `"application/pdf"`, `"image/jpeg"`)

  ## Options

  - `:file_name` — override the filename (default: `"attachment"`)
  """
  @spec upload(
          Client.t(),
          String.t(),
          String.t(),
          String.t(),
          String.t(),
          binary(),
          String.t(),
          keyword()
        ) ::
          {:ok, map()} | {:error, Error.t()}
  def upload(
        client,
        company_id,
        connection_id,
        data_type,
        record_id,
        file_data,
        content_type,
        opts \\ []
      )

  def upload(
        %Client{} = client,
        company_id,
        connection_id,
        data_type,
        record_id,
        file_data,
        content_type,
        opts
      )
      when is_binary(company_id) and is_binary(connection_id) and is_binary(data_type) and
             is_binary(record_id) and is_binary(file_data) and is_binary(content_type) do
    file_name = Keyword.get(opts, :file_name, "attachment")

    path =
      "/companies/#{company_id}/connections/#{connection_id}/push/#{data_type}/#{record_id}/attachments"

    Codat.HTTP.Client.post(
      client.config,
      path,
      file_data,
      api_module: __MODULE__,
      operation: :upload,
      headers: [
        {"content-type", content_type},
        {"content-disposition", ~s(attachment; filename="#{file_name}")}
      ]
    )
  end

  @doc """
  Downloads an attachment as raw bytes.

  ## Example

      {:ok, bytes} = Codat.Accounting.Attachments.download(
        client, company_id, "invoices", invoice_id, attachment_id
      )
      File.write!("invoice.pdf", bytes)
  """
  @spec download(
          Client.t() | String.t(),
          String.t(),
          String.t(),
          String.t(),
          String.t() | keyword()
        ) ::
          {:ok, binary() | map() | list() | nil} | {:error, Error.t()}
  def download(
        client_or_company_id,
        company_or_data_type,
        data_type_or_record_id,
        record_or_attachment_id,
        attachment_or_opts \\ []
      )

  def download(%Client{} = client, company_id, data_type, record_id, attachment_id)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) and
             is_binary(attachment_id) do
    path = "#{attachment_path(company_id, data_type, record_id)}/#{attachment_id}/download"

    Codat.HTTP.Client.get(client.config, path,
      api_module: __MODULE__,
      operation: :download,
      headers: [{"accept", "application/octet-stream"}]
    )
  end

  def download(company_id, data_type, record_id, attachment_id, opts)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) and
             is_binary(attachment_id) do
    download(resolve_client(opts), company_id, data_type, record_id, attachment_id)
  end

  @doc "Deletes an attachment from a record."
  @spec delete(
          Client.t() | String.t(),
          String.t(),
          String.t(),
          String.t(),
          String.t() | keyword()
        ) ::
          {:ok, nil} | {:error, Error.t()}
  def delete(
        client_or_company_id,
        company_or_data_type,
        data_type_or_record_id,
        record_or_attachment_id,
        attachment_or_opts \\ []
      )

  def delete(%Client{} = client, company_id, data_type, record_id, attachment_id)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) and
             is_binary(attachment_id) do
    path = "#{attachment_path(company_id, data_type, record_id)}/#{attachment_id}"
    Codat.HTTP.Client.delete(client.config, path, api_module: __MODULE__, operation: :delete)
  end

  def delete(company_id, data_type, record_id, attachment_id, opts)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) and
             is_binary(attachment_id) do
    delete(resolve_client(opts), company_id, data_type, record_id, attachment_id)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp attachment_path(company_id, data_type, record_id) do
    "/companies/#{company_id}/data/#{data_type}/#{record_id}/attachments"
  end
end
