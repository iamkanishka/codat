defmodule Codat.HTTP.Behaviour do
  @moduledoc """
  Behaviour that `Codat.HTTP.Client` satisfies, exposed for mocking in tests.

  In your application tests you can swap the real HTTP client for `Mox`:

      # test/test_helper.exs
      Mox.defmock(Codat.MockHTTP, for: Codat.HTTP.Behaviour)

      # in a test
      Codat.MockHTTP
      |> expect(:get, fn _config, "/companies", _opts ->
        {:ok, %{"results" => [], "pageNumber" => 1, "pageSize" => 100, "totalResults" => 0}}
      end)

  Configure the adapter per-config:

      config = Codat.Config.new(http_adapter: Codat.MockHTTP)

  """

  alias Codat.Config
  alias Codat.Error

  @type response :: {:ok, map() | list() | binary() | nil} | {:error, Error.t()}

  @callback get(Config.t(), String.t(), keyword()) :: response()
  @callback post(Config.t(), String.t(), map() | list(), keyword()) :: response()
  @callback put(Config.t(), String.t(), map() | list(), keyword()) :: response()
  @callback patch(Config.t(), String.t(), map() | list(), keyword()) :: response()
  @callback delete(Config.t(), String.t(), keyword()) :: response()
end
