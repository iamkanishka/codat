defmodule Codat.Platform.Files do
  @moduledoc """
  Upload and retrieve business documents (files) for a company.

  The Files API lets you store supporting documents alongside financial data —
  bank statements, invoices, receipts, tax returns, etc.

  ## Supported File Types

  Codat accepts PDFs, images (PNG, JPEG), and Excel files. Each file is associated
  with a company and optionally tagged with a date range.

  ## Example

      # Upload a PDF bank statement
      file_data = File.read!("statement.pdf")
      {:ok, _} = Codat.Platform.Files.upload(client, "company-id", file_data, "application/pdf")

      # List all uploaded files
      {:ok, files} = Codat.Platform.Files.list(client, "company-id")

      # Download a specific file
      {:ok, content} = Codat.Platform.Files.download(client, "company-id", "file-id")

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  # ---------------------------------------------------------------------------
  # List
  # ---------------------------------------------------------------------------

  @doc """
  Lists all files uploaded for a company.

  ## Example

      {:ok, files} = Codat.Platform.Files.list(client, "company-id")
      # => [%{"fileId" => "...", "fileName" => "statement.pdf", ...}]

  """
  @spec list(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, list(map())} | {:error, Error.t()}
  def list(client_or_company_id, id_or_opts \\ [])

  def list(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/files",
      api_module: __MODULE__,
      operation: :list
    )
  end

  def list(company_id, opts) when is_binary(company_id) do
    list(resolve_client(opts), company_id)
  end

  # ---------------------------------------------------------------------------
  # Upload
  # ---------------------------------------------------------------------------

  @doc """
  Uploads a file for a company.

  ## Parameters

  - `company_id` — the company to attach the file to
  - `file_data` — binary file contents
  - `content_type` — MIME type (e.g. `"application/pdf"`, `"image/jpeg"`)

  ## Options

  - `:file_name` — override the filename (default: `"upload"`)

  ## Example

      pdf = File.read!("statement.pdf")
      {:ok, _} = Codat.Platform.Files.upload(client, "company-id", pdf, "application/pdf",
        file_name: "jan-2024-statement.pdf"
      )

  """
  @spec upload(Client.t() | String.t(), String.t(), binary(), String.t(), keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def upload(
        client_or_company_id,
        company_or_data,
        data_or_content_type,
        content_type_or_opts,
        opts \\ []
      )

  def upload(%Client{} = client, company_id, file_data, content_type, opts)
      when is_binary(company_id) and is_binary(file_data) and is_binary(content_type) do
    file_name = Keyword.get(opts, :file_name, "upload")

    Codat.HTTP.Client.post(
      client.config,
      "/companies/#{company_id}/files",
      file_data,
      api_module: __MODULE__,
      operation: :upload,
      headers: [
        {"content-type", content_type},
        {"content-disposition", ~s(attachment; filename="#{file_name}")}
      ]
    )
  end

  def upload(company_id, file_data, content_type, opts, [])
      when is_binary(company_id) and is_binary(file_data) and is_binary(content_type) do
    upload(resolve_client(opts), company_id, file_data, content_type, opts)
  end

  # ---------------------------------------------------------------------------
  # Download
  # ---------------------------------------------------------------------------

  @doc """
  Downloads a file's contents by its file ID.

  Returns the raw binary content.

  ## Example

      {:ok, binary} = Codat.Platform.Files.download(client, "company-id", "file-id")
      File.write!("downloaded.pdf", binary)

  """
  @spec download(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, binary() | map() | list() | nil} | {:error, Error.t()}
  def download(client_or_company_id, company_or_file_id, file_or_opts \\ [])

  def download(%Client{} = client, company_id, file_id)
      when is_binary(company_id) and is_binary(file_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/files/#{file_id}/download",
      api_module: __MODULE__,
      operation: :download,
      headers: [{"accept", "application/octet-stream"}]
    )
  end

  def download(company_id, file_id, opts)
      when is_binary(company_id) and is_binary(file_id) do
    download(resolve_client(opts), company_id, file_id)
  end

  # ---------------------------------------------------------------------------
  # Download all (zip)
  # ---------------------------------------------------------------------------

  @doc """
  Downloads all files for a company as a ZIP archive.

  ## Example

      {:ok, zip_bytes} = Codat.Platform.Files.download_all(client, "company-id")
      File.write!("company-docs.zip", zip_bytes)

  """
  @spec download_all(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, binary() | map() | list() | nil} | {:error, Error.t()}
  def download_all(client_or_company_id, id_or_opts \\ [])

  def download_all(%Client{} = client, company_id) when is_binary(company_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/files/download",
      api_module: __MODULE__,
      operation: :download_all,
      headers: [{"accept", "application/zip"}]
    )
  end

  def download_all(company_id, opts) when is_binary(company_id) do
    download_all(resolve_client(opts), company_id)
  end
end
