defmodule Codat.Platform.ConnectionsTest do
  use ExUnit.Case, async: true

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  alias Codat.Platform.Connections
  import Codat.Test.Fixtures

  setup do
    bypass = Bypass.open()
    client = Client.new(api_key: "test-key", base_url: "http://localhost:#{bypass.port}")
    %{bypass: bypass, client: client, company_id: "co-abc"}
  end

  describe "list/3" do
    test "returns paginated connections", %{bypass: bypass, client: client, company_id: cid} do
      body = connection_list(2)

      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/connections", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end)

      assert {:ok, %Pagination{total: 2}} = Connections.list(client, cid)
    end

    test "filters by status", %{bypass: bypass, client: client, company_id: cid} do
      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/connections", fn conn ->
        params = Plug.Conn.fetch_query_params(conn).query_params
        assert params["query"] == "status=Linked"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(connection_list(1)))
      end)

      assert {:ok, _page} = Connections.list(client, cid, query: "status=Linked")
    end
  end

  describe "get/3" do
    test "returns a single connection", %{bypass: bypass, client: client, company_id: cid} do
      conn_data = connection()
      conn_id = conn_data["id"]

      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/connections/#{conn_id}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(conn_data))
      end)

      assert {:ok, ^conn_data} = Connections.get(client, cid, conn_id)
    end
  end

  describe "create/3" do
    test "creates a new connection with platform key", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      new_conn = connection(%{"status" => "PendingAuth"})

      Bypass.expect_once(bypass, "POST", "/companies/#{cid}/connections", fn conn ->
        {:ok, body, updated_conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body)["platformKey"] == "gbol"

        updated_conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(new_conn))
      end)

      assert {:ok, %{"status" => "PendingAuth"}} = Connections.create(client, cid, "gbol")
    end
  end

  describe "delete/3" do
    test "deletes a connection", %{bypass: bypass, client: client, company_id: cid} do
      Bypass.expect_once(bypass, "DELETE", "/companies/#{cid}/connections/conn-1", fn conn ->
        Plug.Conn.send_resp(conn, 204, "")
      end)

      assert {:ok, nil} = Connections.delete(client, cid, "conn-1")
    end
  end

  describe "unlink/3" do
    test "patches connection status to Unlinked", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      unlinked = connection(%{"id" => "conn-1", "status" => "Unlinked"})

      Bypass.expect_once(bypass, "PATCH", "/companies/#{cid}/connections/conn-1", fn conn ->
        {:ok, body, updated_conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body)["status"] == "Unlinked"

        updated_conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(unlinked))
      end)

      assert {:ok, %{"status" => "Unlinked"}} = Connections.unlink(client, cid, "conn-1")
    end
  end

  describe "get_authorization_url/3" do
    test "returns the auth URL for re-linking", %{bypass: bypass, client: client, company_id: cid} do
      response = %{"url" => "https://link.codat.io/link?token=abc123"}

      Bypass.expect_once(
        bypass,
        "GET",
        "/companies/#{cid}/connections/conn-1/authorization",
        fn conn ->
          conn
          |> Plug.Conn.put_resp_content_type("application/json")
          |> Plug.Conn.send_resp(200, Jason.encode!(response))
        end
      )

      assert {:ok, %{"url" => _url}} = Connections.get_authorization_url(client, cid, "conn-1")
    end
  end
end
