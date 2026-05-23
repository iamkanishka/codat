defmodule Codat.Platform.PushOperations do
  @moduledoc """
  Track asynchronous write (push) operations.

  All Codat write operations (create, update, delete) are **asynchronous**.
  The API immediately returns a push operation in `Pending` status.
  Use this module to poll for completion, or subscribe to the appropriate
  webhook event (e.g., `invoices.write.successful`).

  ## Push Operation Statuses

  | Status      | Description                                                       |
  |-------------|-------------------------------------------------------------------|
  | `Pending`   | Operation queued, not yet processed by the integration.           |
  | `Processing`| Operation is being submitted to the accounting platform.          |
  | `Success`   | Operation completed successfully. Data is in the platform.        |
  | `Failed`    | Operation failed. Check `errorMessage` and `validation` fields.   |
  | `TimedOut`  | Operation exceeded the configured `timeoutInMinutes`.             |

  ## Example

      # Create an invoice — returns a push operation immediately
      {:ok, push_op} = Codat.Accounting.Invoices.create(client, company_id, conn_id, body)
      key = push_op["pushOperationKey"]

      # Poll until complete (or subscribe to webhooks instead)
      {:ok, op} = Codat.Platform.PushOperations.poll_until_done(client, company_id, key)
      op["status"]  # => "Success"

  """

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination

  import Codat.API, only: [resolve_client: 1]

  @terminal_statuses ["Success", "Failed", "TimedOut"]
  @default_poll_interval_ms 2_000
  @default_poll_timeout_ms 120_000

  # ---------------------------------------------------------------------------
  # List
  # ---------------------------------------------------------------------------

  @doc """
  Returns a paginated list of push operations for a company.

  ## Options

  - `:page`, `:page_size` — pagination
  - `:query` — filter, e.g. `"status=Failed&&dataType=invoices"`

  ## Example

      {:ok, page} = Codat.Platform.PushOperations.list(client, "company-id")
      {:ok, page} = Codat.Platform.PushOperations.list("company-id", query: "status=Failed")

  """
  @spec list(Client.t() | String.t(), String.t() | keyword(), keyword()) ::
          {:ok, Pagination.t()} | {:error, Error.t()}
  def list(client_or_company_id, company_id_or_opts \\ [], opts \\ [])

  def list(%Client{} = client, company_id, opts) when is_binary(company_id) do
    params = Pagination.to_params(opts)

    case Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/push",
           params: params,
           api_module: __MODULE__,
           operation: :list
         ) do
      {:ok, body} when is_map(body) -> {:ok, Pagination.from_response(body)}
      {:error, _reason} = error -> error
    end
  end

  def list(company_id, opts, []) when is_binary(company_id) do
    list(resolve_client(opts), company_id, opts)
  end

  def list(company_id, [], []) when is_binary(company_id) do
    list(resolve_client([]), company_id, [])
  end

  # ---------------------------------------------------------------------------
  # Get
  # ---------------------------------------------------------------------------

  @doc """
  Returns a single push operation by its key.

  ## Example

      {:ok, op} = Codat.Platform.PushOperations.get(client, "company-id", "push-op-key")
      op["status"]           # => "Success"
      op["dataType"]         # => "invoices"
      op["completedOnUtc"]   # => "2024-01-15T10:30:00Z"

  """
  @spec get(Client.t() | String.t(), String.t(), String.t() | keyword()) ::
          {:ok, map()} | {:error, Error.t()}
  def get(client_or_company_id, company_or_key, key_or_opts \\ [])

  def get(%Client{} = client, company_id, push_key)
      when is_binary(company_id) and is_binary(push_key) do
    Codat.HTTP.Client.get(client.config, "/companies/#{company_id}/push/#{push_key}",
      api_module: __MODULE__,
      operation: :get
    )
  end

  def get(company_id, push_key, opts)
      when is_binary(company_id) and is_binary(push_key) do
    get(resolve_client(opts), company_id, push_key)
  end

  # ---------------------------------------------------------------------------
  # Poll until done
  # ---------------------------------------------------------------------------

  @doc """
  Polls a push operation until it reaches a terminal status (`Success`, `Failed`, `TimedOut`)
  or the polling timeout is exceeded.

  ## Options

  - `:poll_interval` — ms between polls (default: #{@default_poll_interval_ms}ms)
  - `:timeout` — max total wait time in ms (default: #{@default_poll_timeout_ms}ms)

  ## Returns

  - `{:ok, push_op}` with `status: "Success"` on success
  - `{:ok, push_op}` with `status: "Failed"` if the operation failed in the integration
  - `{:error, %Codat.Error{type: :timeout}}` if polling timed out
  - `{:error, %Codat.Error{}}` on HTTP error

  ## Example

      {:ok, op} = Codat.Platform.PushOperations.poll_until_done(
        client, "company-id", "push-key",
        poll_interval: 1_000,
        timeout: 60_000
      )

      case op["status"] do
        "Success" -> IO.puts("Created! ID: " <> op["data"]["id"])
        "Failed"  -> IO.puts("Failed: " <> op["errorMessage"])
      end

  """
  @spec poll_until_done(
          Client.t() | String.t(),
          String.t(),
          String.t() | keyword(),
          keyword()
        ) :: {:ok, map()} | {:error, Error.t()}
  def poll_until_done(
        client_or_company_id,
        company_or_push_key,
        push_key_or_opts \\ [],
        opts \\ []
      )

  def poll_until_done(%Client{} = client, company_id, push_key, opts)
      when is_binary(company_id) and is_binary(push_key) do
    interval = Keyword.get(opts, :poll_interval, @default_poll_interval_ms)
    timeout = Keyword.get(opts, :timeout, @default_poll_timeout_ms)
    deadline = System.monotonic_time(:millisecond) + timeout

    do_poll(client, company_id, push_key, interval, deadline)
  end

  def poll_until_done(company_id, push_key, opts, [])
      when is_binary(company_id) and is_binary(push_key) do
    poll_until_done(resolve_client(opts), company_id, push_key, opts)
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------

  defp do_poll(client, company_id, push_key, interval, deadline) do
    now = System.monotonic_time(:millisecond)

    if now >= deadline do
      {:error,
       %Error{
         type: :timeout,
         message:
           "Push operation #{push_key} did not reach a terminal status within the poll timeout"
       }}
    else
      case get(client, company_id, push_key) do
        {:ok, %{"status" => status} = op} when status in @terminal_statuses ->
          {:ok, op}

        {:ok, _pending_op} ->
          Process.sleep(interval)
          do_poll(client, company_id, push_key, interval, deadline)

        {:error, _reason} = error ->
          error
      end
    end
  end
end
