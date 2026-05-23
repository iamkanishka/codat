defmodule Codat.Platform.Companies do
  @moduledoc """
  Manage Codat companies (your customers).

  A company represents a customer's business entity. Every piece of financial
  data is scoped to a company.

  ## Example

      {:ok, company} = Codat.Platform.Companies.create(client, %{name: "Acme Corp"})
      redirect_to(company["redirect"])
  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  import Codat.API, only: [resolve_client: 1]

  @base_path "/companies"

  @doc """
  Returns a paginated list of companies.

  ## Options

  - `:page`, `:page_size` — pagination
  - `:query` — filter string
  - `:order_by` — sort field
  - `:tags` — filter by tag, e.g. `"region:us-east-1"`
  """
  @spec list(Client.t() | keyword(), keyword()) :: {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, opts) do
    base_params = Pagination.to_params(opts)
    params = append_tags_param(base_params, opts)

    case Codat.HTTP.Client.get(client.config, @base_path,
           params: params,
           api_module: __MODULE__,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def list(opts, []) when is_list(opts) do
    list(resolve_client(opts), opts)
  end

  @doc "Returns a lazy `Stream` of all companies."
  @spec stream(Client.t() | keyword(), keyword()) :: Enumerable.t()
  def stream(client_or_opts \\ [], opts \\ [])

  def stream(%Client{} = client, opts) do
    Pagination.stream(fn page -> list(client, Keyword.put(opts, :page, page)) end)
  end

  def stream(opts, []) when is_list(opts) do
    stream(resolve_client(opts), opts)
  end

  @doc "Fetches a single company by ID."
  @spec get(Client.t() | String.t(), String.t() | keyword()) :: {:ok, map()} | {:error, Error.t()}
  def get(client_or_id, id_or_opts \\ [])

  def get(%Client{} = client, id) when is_binary(id) do
    Codat.HTTP.Client.get(client.config, "#{@base_path}/#{id}",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(id, opts) when is_binary(id) do
    get(resolve_client(opts), id)
  end

  @doc """
  Creates a new company.

  ## Example

      {:ok, company} = Codat.Platform.Companies.create(client, %{
        name: "Acme Corp",
        tags: %{"tenant_id" => "t_123"}
      })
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
  Updates a company's name, description, or tags.

  > **Warning:** Always include all tags you wish to retain. An empty `tags`
  > map removes all existing tags.
  """
  @spec update(Client.t() | String.t(), String.t() | map(), map() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def update(client_or_id, id_or_body, body_or_opts \\ [])

  def update(%Client{} = client, id, body) when is_binary(id) and is_map(body) do
    Codat.HTTP.Client.put(client.config, "#{@base_path}/#{id}", body,
      api_module: __MODULE__,
      operation: :update
    )
  end

  def update(id, body, opts) when is_binary(id) and is_map(body) do
    update(resolve_client(opts), id, body)
  end

  @doc "Permanently deletes a company and all its data."
  @spec delete(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, nil} | {:error, Error.t()}
  def delete(client_or_id, id_or_opts \\ [])

  def delete(%Client{} = client, id) when is_binary(id) do
    Codat.HTTP.Client.delete(client.config, "#{@base_path}/#{id}",
      api_module: __MODULE__,
      operation: :delete
    )
  end

  def delete(id, opts) when is_binary(id) do
    delete(resolve_client(opts), id)
  end

  @doc "Generates a short-lived access token for the Link flow."
  @spec get_access_token(Client.t() | String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get_access_token(client_or_id, id_or_opts \\ [])

  def get_access_token(%Client{} = client, id) when is_binary(id) do
    Codat.HTTP.Client.post(client.config, "#{@base_path}/#{id}/accessToken", %{},
      api_module: __MODULE__,
      operation: :get_access_token
    )
  end

  def get_access_token(id, opts) when is_binary(id) do
    get_access_token(resolve_client(opts), id)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp append_tags_param(params, opts) do
    case Keyword.get(opts, :tags) do
      nil -> params
      tags -> [{:tags, tags} | params]
    end
  end
end
