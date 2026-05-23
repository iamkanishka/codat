defmodule Codat.Platform.APIKeys do
  @moduledoc """
  Manage Codat API keys programmatically.

  You can have up to 10 active keys. The last remaining key cannot be deleted.
  Keys are only shown in full at creation time — store them immediately.
  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  alias Codat.Platform.Shared
  import Codat.API, only: [resolve_client: 1]

  @base_path "/apiKeys"

  @doc """
  Lists all API keys for the authenticated account.

  ## Example

      {:ok, page} = Codat.Platform.APIKeys.list(client)
  """
  @spec list(Client.t() | keyword(), keyword()) :: {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, opts) do
    Shared.paginated_get(client.config, @base_path, opts, __MODULE__, :list)
  end

  def list(opts, []) when is_list(opts) do
    list(resolve_client(opts), opts)
  end

  @doc """
  Creates a new API key. The full key value is only visible in the response.

  ## Example

      {:ok, key} = Codat.Platform.APIKeys.create(client, %{name: "Production"})
      key["apiKey"]  # store this immediately!
  """
  @spec create(Client.t() | map(), map() | keyword()) :: {:ok, map()} | {:error, Error.t()}
  def create(client_or_body, body_or_opts \\ [])

  def create(%Client{} = client, body) when is_map(body) do
    Codat.HTTP.Client.post(client.config, @base_path, body,
      api_module: __MODULE__,
      operation: :create
    )
  end

  def create(body, opts) when is_map(body) do
    create(resolve_client(opts), body)
  end

  @doc """
  Deletes an API key by its ID.

  ## Example

      {:ok, nil} = Codat.Platform.APIKeys.delete(client, "key-id")
  """
  @spec delete(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, nil} | {:error, Error.t()}
  def delete(client_or_id, id_or_opts \\ [])

  def delete(%Client{} = client, key_id) when is_binary(key_id) do
    Codat.HTTP.Client.delete(client.config, "#{@base_path}/#{key_id}",
      api_module: __MODULE__,
      operation: :delete
    )
  end

  def delete(key_id, opts) when is_binary(key_id) do
    delete(resolve_client(opts), key_id)
  end
end
