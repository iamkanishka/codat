defmodule Codat.API do
  @moduledoc """
  The `use Codat.API` macro that powers all Codat resource modules.

  Generates standard CRUD, pagination, streaming, and write-model functions.

  ## Usage

      defmodule Codat.Accounting.Invoices do
        use Codat.API,
          base_path:  "/companies/:company_id/connections/:connection_id/push/invoices",
          list_path:  "/companies/:company_id/data/invoices",
          data_type:  "invoices",
          supports:   [:list, :get, :create, :update, :delete,
                       :get_create_model, :get_update_model, :stream, :fetch_all]
      end
  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  @all_operations [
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

  @type response :: {:ok, map() | list() | nil} | {:error, Error.t()}
  @type page_response :: {:ok, Pagination.t()} | {:error, Error.t()}

  defmacro __using__(opts) do
    base_path = Keyword.fetch!(opts, :base_path)
    list_path = Keyword.get(opts, :list_path, base_path)
    data_type = Keyword.fetch!(opts, :data_type)
    supports = Keyword.get(opts, :supports, @all_operations)

    [
      inject_aliases(),
      maybe_list(supports, data_type, list_path),
      maybe_stream(supports),
      maybe_fetch_all(supports, data_type),
      maybe_get(supports, data_type, base_path),
      maybe_create(supports, data_type, base_path),
      maybe_update(supports, data_type, base_path),
      maybe_delete(supports, data_type, base_path),
      maybe_get_create_model(supports, data_type, base_path),
      maybe_get_update_model(supports, data_type, base_path)
    ]
  end

  defp inject_aliases do
    quote do
      alias Codat.Client
      alias Codat.Error
      alias Codat.Pagination
      import Codat.API, only: [resolve_client: 1, build_path: 2]
      @__module__ __MODULE__
    end
  end

  defp maybe_list(supports, data_type, list_path) do
    if :list in supports, do: gen_list(data_type, list_path)
  end

  defp gen_list(data_type, list_path) do
    quote do
      @doc "Returns a paginated list of #{unquote(data_type)}."
      @spec list(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
              {:ok, Pagination.t()} | {:error, Error.t()}
      def list(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

      def list(%Client{} = client, company_id, opts) when is_binary(company_id) do
        Codat.API.do_list(client, unquote(list_path), company_id, opts, @__module__)
      end

      def list(company_id, opts, []) when is_binary(company_id) and is_list(opts) do
        list(resolve_client(opts), company_id, opts)
      end

      def list(company_id, [], []) when is_binary(company_id) do
        list(resolve_client([]), company_id, [])
      end
    end
  end

  defp maybe_stream(supports) do
    if :stream in supports, do: gen_stream()
  end

  defp gen_stream do
    quote do
      @doc "Returns a lazy `Stream` of all results."
      @spec stream(Client.t() | String.t(), String.t() | keyword(), keyword()) :: Enumerable.t()
      def stream(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

      def stream(%Client{} = client, company_id, opts) when is_binary(company_id) do
        Pagination.stream(fn page -> list(client, company_id, Keyword.put(opts, :page, page)) end)
      end

      def stream(company_id, opts, []) when is_binary(company_id) and is_list(opts) do
        stream(resolve_client(opts), company_id, opts)
      end

      def stream(company_id, [], []) when is_binary(company_id) do
        stream(resolve_client([]), company_id, [])
      end
    end
  end

  defp maybe_fetch_all(supports, data_type) do
    if :fetch_all in supports, do: gen_fetch_all(data_type)
  end

  defp gen_fetch_all(data_type) do
    quote do
      @doc "Fetches all #{unquote(data_type)} across all pages concurrently."
      @spec fetch_all(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
              {:ok, list(map())} | {:error, Error.t()}
      def fetch_all(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

      def fetch_all(%Client{} = client, company_id, opts) when is_binary(company_id) do
        Pagination.fetch_all(
          fn page -> list(client, company_id, Keyword.put(opts, :page, page)) end,
          opts
        )
      end

      def fetch_all(company_id, opts, []) when is_binary(company_id) and is_list(opts) do
        fetch_all(resolve_client(opts), company_id, opts)
      end

      def fetch_all(company_id, [], []) when is_binary(company_id) do
        fetch_all(resolve_client([]), company_id, [])
      end
    end
  end

  defp maybe_get(supports, data_type, base_path) do
    if :get in supports, do: gen_get(data_type, base_path)
  end

  defp gen_get(data_type, base_path) do
    quote do
      @doc "Fetches a single #{unquote(data_type)} by ID."
      @spec get(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
              {:ok, map()} | {:error, Error.t()}
      def get(client_or_company_id, company_or_resource_id, resource_id_or_opts \\ [])

      def get(%Client{} = client, company_id, resource_id)
          when is_binary(company_id) and is_binary(resource_id) do
        path = build_path(unquote(base_path), company_id: company_id, id: resource_id)
        Codat.API.http_get(client, path, @__module__, :get)
      end

      def get(company_id, resource_id, opts)
          when is_binary(company_id) and is_binary(resource_id) do
        get(resolve_client(opts), company_id, resource_id)
      end
    end
  end

  defp maybe_create(supports, data_type, base_path) do
    if :create in supports, do: gen_create(data_type, base_path)
  end

  defp gen_create(data_type, base_path) do
    quote do
      @doc "Creates a new #{unquote(data_type)} (async). Returns a push operation."
      @spec create(Client.t() | String.t(), String.t(), String.t() | map(), map() | keyword()) ::
              {:ok, map()} | {:error, Error.t()}
      def create(client_or_company_id, company_or_conn_id, conn_or_body, body_or_opts \\ %{})

      def create(%Client{} = client, company_id, connection_id, body)
          when is_binary(company_id) and is_binary(connection_id) and is_map(body) do
        path =
          build_path(unquote(base_path), company_id: company_id, connection_id: connection_id)

        Codat.API.http_post(client, path, body, @__module__, :create)
      end

      def create(company_id, connection_id, body, opts)
          when is_binary(company_id) and is_binary(connection_id) and is_map(body) do
        create(resolve_client(opts), company_id, connection_id, body)
      end
    end
  end

  defp maybe_update(supports, data_type, base_path) do
    if :update in supports, do: gen_update(data_type, base_path)
  end

  defp gen_update(data_type, base_path) do
    quote do
      @doc "Updates an existing #{unquote(data_type)} (async)."
      @spec update(
              Client.t() | String.t(),
              String.t(),
              String.t(),
              String.t() | map(),
              map() | keyword()
            ) :: {:ok, map()} | {:error, Error.t()}
      def update(
            client_or_company_id,
            company_or_conn_id,
            conn_or_resource_id,
            resource_or_body,
            body_or_opts \\ %{}
          )

      def update(%Client{} = client, company_id, connection_id, resource_id, body)
          when is_map(body) do
        Codat.API.do_update(
          client,
          unquote(base_path),
          company_id,
          connection_id,
          resource_id,
          body,
          @__module__
        )
      end

      def update(company_id, connection_id, resource_id, body, opts)
          when is_map(body) do
        update(resolve_client(opts), company_id, connection_id, resource_id, body)
      end
    end
  end

  defp maybe_delete(supports, data_type, base_path) do
    if :delete in supports, do: gen_delete(data_type, base_path)
  end

  defp gen_delete(data_type, base_path) do
    quote do
      @doc "Deletes a #{unquote(data_type)} by ID (async)."
      @spec delete(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
              {:ok, nil} | {:error, Error.t()}
      def delete(client_or_company_id, company_or_resource_id, resource_id_or_opts \\ [])

      def delete(%Client{} = client, company_id, resource_id)
          when is_binary(company_id) and is_binary(resource_id) do
        path = build_path(unquote(base_path), company_id: company_id, id: resource_id)
        Codat.API.http_delete(client, path, @__module__, :delete)
      end

      def delete(company_id, resource_id, opts)
          when is_binary(company_id) and is_binary(resource_id) do
        delete(resolve_client(opts), company_id, resource_id)
      end
    end
  end

  defp maybe_get_create_model(supports, data_type, base_path) do
    if :get_create_model in supports, do: gen_get_create_model(data_type, base_path)
  end

  defp gen_get_create_model(data_type, base_path) do
    quote do
      @doc "Returns the push model for creating #{unquote(data_type)}."
      @spec get_create_model(Client.t() | String.t(), String.t(), keyword()) ::
              {:ok, map()} | {:error, Error.t()}
      def get_create_model(client_or_company_id, company_or_conn_id, opts \\ [])

      def get_create_model(%Client{} = client, company_id, opts) when is_binary(company_id) do
        conn_id = Keyword.get(opts, :connection_id, "{connection_id}")

        path =
          build_path(unquote(base_path) <> "/model",
            company_id: company_id,
            connection_id: conn_id
          )

        Codat.API.http_get(client, path, @__module__, :get_create_model)
      end

      def get_create_model(company_id, opts, []) when is_binary(company_id) do
        get_create_model(resolve_client(opts), company_id, opts)
      end
    end
  end

  defp maybe_get_update_model(supports, data_type, base_path) do
    if :get_update_model in supports, do: gen_get_update_model(data_type, base_path)
  end

  defp gen_get_update_model(data_type, base_path) do
    quote do
      @doc "Returns the push model for updating a #{unquote(data_type)} record."
      @spec get_update_model(
              Client.t() | String.t(),
              String.t(),
              String.t() | keyword(),
              keyword()
            ) :: {:ok, map()} | {:error, Error.t()}
      def get_update_model(
            client_or_company_id,
            company_or_conn_id,
            conn_or_resource_id,
            resource_id_or_opts \\ []
          )

      def get_update_model(%Client{} = client, company_id, resource_id, _opts)
          when is_binary(company_id) and is_binary(resource_id) do
        path =
          build_path(unquote(base_path) <> "/{id}/model", company_id: company_id, id: resource_id)

        Codat.API.http_get(client, path, @__module__, :get_update_model)
      end

      def get_update_model(company_id, resource_id, opts, [])
          when is_binary(company_id) and is_binary(resource_id) do
        get_update_model(resolve_client(opts), company_id, resource_id, opts)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Public helpers — used from macro-generated code and as shared delegates
  # ---------------------------------------------------------------------------

  @doc false
  @spec resolve_client(keyword()) :: Client.t()
  def resolve_client(opts) when is_list(opts) do
    opts |> Keyword.take([:api_key, :base_url]) |> Client.new()
  end

  @doc false
  @spec build_path(String.t(), keyword()) :: String.t()
  def build_path(path_template, params) do
    Enum.reduce(params, path_template, fn {key, value}, acc ->
      str_value = to_string(value)

      acc
      |> String.replace(":#{key}", str_value)
      |> String.replace("{#{key}}", str_value)
    end)
  end

  @doc false
  @spec do_list(Client.t(), String.t(), String.t(), keyword(), module()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def do_list(%Client{} = client, list_path, company_id, opts, api_module) do
    path = build_path(list_path, company_id: company_id)
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, path,
           params: params,
           api_module: api_module,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  @doc false
  @spec do_update(Client.t(), String.t(), String.t(), String.t(), String.t(), map(), module()) ::
          {:ok, map()} | {:error, Error.t()}
  def do_update(
        %Client{} = client,
        base_path,
        company_id,
        connection_id,
        resource_id,
        body,
        api_module
      ) do
    path =
      build_path(base_path, company_id: company_id, connection_id: connection_id, id: resource_id)

    Codat.HTTP.Client.put(client.config, path, body, api_module: api_module, operation: :update)
  end

  @doc false
  @spec http_get(Client.t(), String.t(), module(), atom()) ::
          {:ok, map() | list() | nil} | {:error, Error.t()}
  def http_get(%Client{} = client, path, api_module, operation) do
    Codat.HTTP.Client.get(client.config, path, api_module: api_module, operation: operation)
  end

  @doc false
  @spec http_post(Client.t(), String.t(), map(), module(), atom()) ::
          {:ok, map() | list() | nil} | {:error, Error.t()}
  def http_post(%Client{} = client, path, body, api_module, operation) do
    Codat.HTTP.Client.post(client.config, path, body,
      api_module: api_module,
      operation: operation
    )
  end

  @doc false
  @spec http_delete(Client.t(), String.t(), module(), atom()) ::
          {:ok, nil} | {:error, Error.t()}
  def http_delete(%Client{} = client, path, api_module, operation) do
    Codat.HTTP.Client.delete(client.config, path, api_module: api_module, operation: operation)
  end
end
