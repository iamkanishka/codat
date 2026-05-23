defmodule Codat.Accounting.InvoicesTest do
  use ExUnit.Case, async: true

  alias Codat.Accounting.Invoices
  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  import Codat.Test.Fixtures

  setup do
    bypass = Bypass.open()
    client = Client.new(api_key: "test-key", base_url: "http://localhost:#{bypass.port}")
    %{bypass: bypass, client: client, company_id: "co-abc-123", conn_id: "conn-xyz-456"}
  end

  describe "list/3" do
    test "returns a paginated list of invoices", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      body = invoice_list(3)

      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end)

      assert {:ok, %Pagination{total: 3, results: [_i1, _i2, _i3]}} = Invoices.list(client, cid)
    end

    test "passes query and order_by params", %{bypass: bypass, client: client, company_id: cid} do
      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        params = Plug.Conn.fetch_query_params(conn).query_params
        assert params["query"] == "status=Open&&amountDue>0"
        assert params["orderBy"] == "-issueDate"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(invoice_list(0)))
      end)

      assert {:ok, _page} =
               Invoices.list(client, cid,
                 query: "status=Open&&amountDue>0",
                 order_by: "-issueDate"
               )
    end

    test "handles empty result set", %{bypass: bypass, client: client, company_id: cid} do
      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(invoice_list(0)))
      end)

      assert {:ok, %Pagination{results: [], total: 0, has_more?: false}} =
               Invoices.list(client, cid)
    end

    test "returns error on server failure", %{bypass: bypass, client: client, company_id: cid} do
      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(
          500,
          Jason.encode!(%{"message" => "Internal error", "correlationId" => "c123"})
        )
      end)

      assert {:error, %Error{type: :server_error, correlation_id: "c123"}} =
               Invoices.list(client, cid)
    end
  end

  describe "get/3" do
    test "fetches a single invoice by ID", %{bypass: bypass, client: client, company_id: cid} do
      inv = invoice()
      id = inv["id"]

      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices/#{id}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(inv))
      end)

      assert {:ok, ^inv} = Invoices.get(client, cid, id)
    end

    test "returns not_found for unknown invoice", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      Bypass.expect_once(bypass, "GET", "/companies/#{cid}/data/invoices/bad-id", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(404, Jason.encode!(%{"message" => "Not found"}))
      end)

      assert {:error, %Error{type: :not_found}} = Invoices.get(client, cid, "bad-id")
    end
  end

  describe "create/4" do
    test "creates an invoice and returns push operation", %{
      bypass: bypass,
      client: client,
      company_id: cid,
      conn_id: conn_id
    } do
      op = push_operation(%{"dataType" => "invoices"})
      body = %{issueDate: "2024-01-01", customerRef: %{id: "cust-1"}, lineItems: []}

      Bypass.expect_once(
        bypass,
        "POST",
        "/companies/#{cid}/connections/#{conn_id}/push/invoices",
        fn conn ->
          {:ok, req_body, updated_conn} = Plug.Conn.read_body(conn)
          assert Jason.decode!(req_body)["issueDate"] == "2024-01-01"

          updated_conn
          |> Plug.Conn.put_resp_content_type("application/json")
          |> Plug.Conn.send_resp(200, Jason.encode!(op))
        end
      )

      assert {:ok, %{"status" => "Pending", "dataType" => "invoices"}} =
               Invoices.create(client, cid, conn_id, body)
    end

    test "returns bad_request when body is invalid", %{
      bypass: bypass,
      client: client,
      company_id: cid,
      conn_id: conn_id
    } do
      Bypass.expect_once(
        bypass,
        "POST",
        "/companies/#{cid}/connections/#{conn_id}/push/invoices",
        fn conn ->
          conn
          |> Plug.Conn.put_resp_content_type("application/json")
          |> Plug.Conn.send_resp(400, Jason.encode!(%{"message" => "issueDate is required"}))
        end
      )

      assert {:error, %Error{type: :bad_request}} = Invoices.create(client, cid, conn_id, %{})
    end
  end

  describe "stream/3" do
    test "lazily fetches all invoices across pages", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      page1 = %{
        "results" => [invoice(%{"id" => "inv-1"}), invoice(%{"id" => "inv-2"})],
        "pageNumber" => 1,
        "pageSize" => 2,
        "totalResults" => 3
      }

      page2 = %{
        "results" => [invoice(%{"id" => "inv-3"})],
        "pageNumber" => 2,
        "pageSize" => 2,
        "totalResults" => 3
      }

      counter = :counters.new(1, [])

      Bypass.stub(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        :counters.add(counter, 1, 1)
        page = if :counters.get(counter, 1) == 1, do: page1, else: page2

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(page))
      end)

      stream = Invoices.stream(client, cid, page_size: 2)
      ids = Enum.map(stream, & &1["id"])
      assert ids == ["inv-1", "inv-2", "inv-3"]
    end

    test "fetches only one page when Stream.take(1) is used", %{
      bypass: bypass,
      client: client,
      company_id: cid
    } do
      counter = :counters.new(1, [])

      Bypass.stub(bypass, "GET", "/companies/#{cid}/data/invoices", fn conn ->
        :counters.add(counter, 1, 1)

        page = %{
          "results" => Enum.map(1..100, fn i -> invoice(%{"id" => "inv-#{i}"}) end),
          "pageNumber" => 1,
          "pageSize" => 100,
          "totalResults" => 10_000
        }

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(page))
      end)

      all_items = Invoices.stream(client, cid)
      result = Enum.take(all_items, 1)
      assert length(result) == 1
      assert :counters.get(counter, 1) == 1
    end
  end

  describe "get_attachments/3" do
    test "returns attachments for an invoice", %{bypass: bypass, client: client, company_id: cid} do
      attachments = %{"attachments" => [%{"id" => "att-1", "fileName" => "invoice.pdf"}]}

      Bypass.expect_once(
        bypass,
        "GET",
        "/companies/#{cid}/data/invoices/inv-1/attachments",
        fn conn ->
          conn
          |> Plug.Conn.put_resp_content_type("application/json")
          |> Plug.Conn.send_resp(200, Jason.encode!(attachments))
        end
      )

      assert {:ok, ^attachments} = Invoices.get_attachments(client, cid, "inv-1")
    end
  end
end
