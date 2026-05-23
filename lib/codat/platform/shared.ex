defmodule Codat.Platform.Shared do
  @moduledoc false
  # Internal shared helpers for Platform API modules.

  alias Codat.Error
  alias Codat.Pagination

  @doc false
  @spec paginated_get(map(), String.t(), keyword(), module(), atom()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def paginated_get(config, path, opts, api_module, operation) do
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(config, path,
           params: params,
           api_module: api_module,
           operation: operation
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end
end
