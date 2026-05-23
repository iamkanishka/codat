defmodule Codat.Platform.PushOperationsTest do
  use ExUnit.Case, async: true

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  alias Codat.Platform.PushOperations
  import Codat.Test.Fixtures

  setup do
    bypass = Bypass.open()
    client = Client.new(api_key: "test-key", base_url: "http://localhost:#{bypass.port}")
    %{bypass: bypass, client: client}
  end

  describe "list/3" do
    test "returns paginated push operations", %{bypass: bypass, client: client} do
      body = %{
        "results" => [push_operation(), completed_push_operation()],
        "pageNumber" => 1,
        "pageSize" => 100,
        "totalResults" => 2
      }

      Bypass.expect_once(bypass, "GET", "/companies/co-1/push", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end)

      assert {:ok, %Pagination{total: 2}} = PushOperations.list(client, "co-1")
    end

    test "supports query filtering", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies/co-1/push", fn conn ->
        params = Plug.Conn.fetch_query_params(conn).query_params
        assert params["query"] == "status=Failed"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(
          200,
          Jason.encode!(%{
            "results" => [],
            "pageNumber" => 1,
            "pageSize" => 100,
            "totalResults" => 0
          })
        )
      end)

      assert {:ok, _page} = PushOperations.list(client, "co-1", query: "status=Failed")
    end
  end

  describe "get/3" do
    test "returns a single push operation", %{bypass: bypass, client: client} do
      op = push_operation()
      key = op["pushOperationKey"]

      Bypass.expect_once(bypass, "GET", "/companies/co-1/push/#{key}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(op))
      end)

      assert {:ok, ^op} = PushOperations.get(client, "co-1", key)
    end

    test "returns not_found for invalid key", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies/co-1/push/bad-key", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{"message" => "Not found"}))
      end)

      assert {:error, %Error{type: :not_found}} = PushOperations.get(client, "co-1", "bad-key")
    end
  end

  describe "poll_until_done/4" do
    test "returns immediately when already in terminal state", %{bypass: bypass, client: client} do
      op = completed_push_operation()
      key = op["pushOperationKey"]

      Bypass.expect_once(bypass, "GET", "/companies/co-1/push/#{key}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(op))
      end)

      assert {:ok, %{"status" => "Success"}} = PushOperations.poll_until_done(client, "co-1", key)
    end

    test "polls multiple times until operation completes", %{bypass: bypass, client: client} do
      key = "poll-key"
      pending = push_operation(%{"pushOperationKey" => key, "status" => "Pending"})
      processing = push_operation(%{"pushOperationKey" => key, "status" => "Processing"})
      done = completed_push_operation(%{"pushOperationKey" => key})

      agent = start_supervised!({Agent, fn -> [pending, processing, done] end})

      Bypass.stub(bypass, "GET", "/companies/co-1/push/#{key}", fn conn ->
        response = Agent.get_and_update(agent, fn [h | t] -> {h, t} end)

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(response))
      end)

      assert {:ok, %{"status" => "Success"}} =
               PushOperations.poll_until_done(client, "co-1", key,
                 poll_interval: 1,
                 timeout: 5_000
               )
    end

    test "returns :timeout error when operation never completes", %{
      bypass: bypass,
      client: client
    } do
      key = "never-done-key"
      pending = push_operation(%{"pushOperationKey" => key, "status" => "Pending"})

      Bypass.stub(bypass, "GET", "/companies/co-1/push/#{key}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(pending))
      end)

      assert {:error, %Error{type: :timeout}} =
               PushOperations.poll_until_done(client, "co-1", key, poll_interval: 1, timeout: 10)
    end

    test "returns ok with Failed operation when integration rejects it", %{
      bypass: bypass,
      client: client
    } do
      key = "fail-key"
      op = failed_push_operation(%{"pushOperationKey" => key})

      Bypass.expect_once(bypass, "GET", "/companies/co-1/push/#{key}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(op))
      end)

      assert {:ok, %{"status" => "Failed"}} = PushOperations.poll_until_done(client, "co-1", key)
    end
  end
end
