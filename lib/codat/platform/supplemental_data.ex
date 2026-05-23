defmodule Codat.Platform.SupplementalData do
  @moduledoc """
  Configure supplemental data — extra fields pulled from an integration and
  merged into standard Codat data type responses.

  Supplemental data allows you to capture integration-specific fields that
  Codat doesn't expose by default (e.g., custom fields in QuickBooks, extra
  metadata in Xero) and have them returned alongside the standard fields.

  ## How It Works

  1. Configure a supplemental data property for a data type + integration pair
  2. When Codat syncs that data type, it pulls the extra fields from the integration
  3. The extra fields appear in `supplementalData.content` on each record

  ## Example

      # Configure supplemental data for invoices in QuickBooks Online
      {:ok, _} = Codat.Platform.SupplementalData.configure(client,
        "invoices",    # Codat data type
        "gbol",        # Integration key (QuickBooks Online)
        %{
          supplementalDataConfig: %{
            "CustomField1" => %{
              dataType: "invoices",
              pullData: %{
                "invoices" => "CustomField1.DefinitionId"   # Path in QBO API
              }
            }
          }
        }
      )

      # Now GET /companies/{id}/data/invoices will include:
      # %{
      #   "id" => "inv-1",
      #   ...standard fields...
      #   "supplementalData" => %{
      #     "content" => %{"CustomField1" => "value"}
      #   }
      # }

  """

  alias Codat.Client
  alias Codat.Error

  import Codat.API, only: [resolve_client: 1]

  @base "/integrations/:integration_key/dataTypes/:data_type/configuration"

  # ---------------------------------------------------------------------------
  # Get
  # ---------------------------------------------------------------------------

  @doc """
  Returns the supplemental data configuration for a data type and integration.

  ## Example

      {:ok, config} = Codat.Platform.SupplementalData.get_config(
        client, "invoices", "gbol"
      )

  """
  @spec get_config(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_config(client_or_data_type, data_type_or_integration, integration_or_opts \\ [])

  def get_config(%Client{} = client, data_type, integration_key)
      when is_binary(data_type) and is_binary(integration_key) do
    path = build_path(integration_key, data_type)
    Codat.HTTP.Client.get(client.config, path, api_module: __MODULE__, operation: :get_config)
  end

  def get_config(data_type, integration_key, opts)
      when is_binary(data_type) and is_binary(integration_key) do
    get_config(resolve_client(opts), data_type, integration_key)
  end

  # ---------------------------------------------------------------------------
  # Configure
  # ---------------------------------------------------------------------------

  @doc """
  Sets the supplemental data configuration for a data type + integration pair.

  ## Parameters

  - `data_type` — Codat data type, e.g. `"invoices"`, `"bills"`, `"customers"`
  - `integration_key` — integration platform key, e.g. `"gbol"` (QuickBooks Online)
  - `body` — configuration body (see module docs for shape)

  ## Example

      {:ok, _} = Codat.Platform.SupplementalData.configure(client,
        "invoices", "gbol",
        %{
          supplementalDataConfig: %{
            "PONumber" => %{
              dataType: "invoices",
              pullData: %{"invoices" => "PONumber"}
            }
          }
        }
      )

  """
  @spec configure(
          Client.t() | String.t(),
          String.t(),
          String.t() | map(),
          map() | keyword()
        ) :: {:ok, map()} | {:error, Error.t()}
  def configure(
        client_or_data_type,
        data_type_or_integration,
        integration_or_body,
        body_or_opts \\ %{}
      )

  def configure(%Client{} = client, data_type, integration_key, body)
      when is_binary(data_type) and is_binary(integration_key) and is_map(body) do
    path = build_path(integration_key, data_type)

    Codat.HTTP.Client.put(client.config, path, body,
      api_module: __MODULE__,
      operation: :configure
    )
  end

  def configure(data_type, integration_key, body, opts)
      when is_binary(data_type) and is_binary(integration_key) and is_map(body) do
    configure(resolve_client(opts), data_type, integration_key, body)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp build_path(integration_key, data_type) do
    @base
    |> String.replace(":integration_key", integration_key)
    |> String.replace(":data_type", data_type)
  end
end

defmodule Codat.Platform.CustomData do
  @moduledoc """
  Read custom data pulled from integrations via supplemental data configuration.

  After configuring supplemental data via `Codat.Platform.SupplementalData`,
  you can read the custom fields using the standard list/get endpoints —
  they will appear in the `supplementalData.content` map on each record.

  This module also provides access to raw custom data endpoints for integrations
  that support them (e.g. reading raw QuickBooks objects by their native type).

  ## Example

      # Read invoices — supplementalData is included automatically
      {:ok, page} = Codat.Accounting.Invoices.list(client, company_id)

      invoice = hd(page.results)
      invoice["supplementalData"]["content"]["PONumber"]  # => "PO-4521"

  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  import Codat.API, only: [resolve_client: 1]

  @doc """
  Returns a paginated list of custom data records for a company and data type.

  This reads from the raw integration data pulled by Codat (not normalized).

  ## Example

      {:ok, page} = Codat.Platform.CustomData.list(client, company_id, "CustomTransaction")

  """
  @spec list(Client.t() | String.t(), String.t(), String.t() | keyword(), keyword()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_company_id, company_or_data_type, data_type_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, company_id, data_type, opts)
      when is_binary(company_id) and is_binary(data_type) do
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/data/#{data_type}",
           params: params,
           api_module: __MODULE__,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def list(company_id, data_type, opts, [])
      when is_binary(company_id) and is_binary(data_type) do
    list(resolve_client(opts), company_id, data_type, opts)
  end

  def list(company_id, data_type, [], [])
      when is_binary(company_id) and is_binary(data_type) do
    list(resolve_client([]), company_id, data_type, [])
  end

  @doc """
  Returns a single custom data record by ID.

  ## Example

      {:ok, record} = Codat.Platform.CustomData.get(client, company_id, "CustomTransaction", "record-id")

  """
  @spec get(Client.t() | String.t(), String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_or_data_type, data_type_or_id, id_or_opts \\ [])

  def get(%Client{} = client, company_id, data_type, record_id)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) do
    Codat.HTTP.Client.get(
      client.config,
      "/companies/#{company_id}/data/#{data_type}/#{record_id}",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, data_type, record_id, opts)
      when is_binary(company_id) and is_binary(data_type) and is_binary(record_id) do
    get(resolve_client(opts), company_id, data_type, record_id)
  end
end
