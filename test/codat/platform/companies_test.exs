defmodule Codat.Platform.CompaniesTest do
  use ExUnit.Case, async: true

  alias Codat.Client
  alias Codat.Error
  alias Codat.Pagination
  alias Codat.Platform.Companies
  import Codat.Test.Fixtures

  setup do
    bypass = Bypass.open()
    client = Client.new(api_key: "test-key", base_url: "http://localhost:#{bypass.port}")
    %{bypass: bypass, client: client}
  end

  describe "list/2" do
    test "returns a paginated list of companies", %{bypass: bypass, client: client} do
      body = company_list(2)

      Bypass.expect_once(bypass, "GET", "/companies", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(body))
      end)

      assert {:ok, %Pagination{results: [_c1, _c2], total: 2, has_more?: false}} =
               Companies.list(client)
    end

    test "includes pagination params", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies", fn conn ->
        params = Plug.Conn.fetch_query_params(conn).query_params
        assert params["pageNumber"] == "2"
        assert params["pageSize"] == "50"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(company_list(0)))
      end)

      assert {:ok, _page} = Companies.list(client, page: 2, page_size: 50)
    end

    test "includes query param when provided", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies", fn conn ->
        params = Plug.Conn.fetch_query_params(conn).query_params
        assert params["query"] == "name=Acme"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(company_list(1)))
      end)

      assert {:ok, _page} = Companies.list(client, query: "name=Acme")
    end

    test "returns error on 401", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(401, Jason.encode!(%{"message" => "Unauthorized"}))
      end)

      assert {:error, %Error{type: :unauthorized}} = Companies.list(client)
    end

    test "returns error on 429 after exhausting retries", %{bypass: bypass, client: client} do
      Bypass.stub(bypass, "GET", "/companies", fn conn ->
        conn
        |> Plug.Conn.put_resp_header("retry-after", "0")
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(429, Jason.encode!(%{"message" => "Rate limited"}))
      end)

      assert {:error, %Error{type: :rate_limited}} = Companies.list(client)
    end

    test "sends the correct Authorization header", %{bypass: bypass, client: client} do
      expected_auth = "Basic #{Base.encode64("test-key")}"

      Bypass.expect_once(bypass, "GET", "/companies", fn conn ->
        assert Plug.Conn.get_req_header(conn, "authorization") == [expected_auth]

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(company_list(0)))
      end)

      assert {:ok, _page} = Companies.list(client)
    end
  end

  describe "get/2" do
    test "returns a single company", %{bypass: bypass, client: client} do
      c = company()

      Bypass.expect_once(bypass, "GET", "/companies/#{c["id"]}", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(c))
      end)

      assert {:ok, ^c} = Companies.get(client, c["id"])
    end

    test "returns :not_found error for unknown company", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "GET", "/companies/unknown", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(
          404,
          Jason.encode!(%{"message" => "Company not found", "correlationId" => "corr_123"})
        )
      end)

      assert {:error, %Error{type: :not_found, correlation_id: "corr_123"}} =
               Companies.get(client, "unknown")
    end
  end

  describe "create/2" do
    test "creates a new company and returns it", %{bypass: bypass, client: client} do
      new_company = company()

      Bypass.expect_once(bypass, "POST", "/companies", fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body)["name"] == "New Company"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(new_company))
      end)

      assert {:ok, ^new_company} = Companies.create(client, %{name: "New Company"})
    end

    test "includes tags in the request body", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "POST", "/companies", fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body)["tags"] == %{"tenant_id" => "t_123"}

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(company()))
      end)

      assert {:ok, _company} =
               Companies.create(client, %{name: "New Co", tags: %{"tenant_id" => "t_123"}})
    end
  end

  describe "update/3" do
    test "updates a company", %{bypass: bypass, client: client} do
      id = "company-id"
      updated = company(%{"name" => "Updated Name"})

      Bypass.expect_once(bypass, "PUT", "/companies/#{id}", fn conn ->
        {:ok, body, conn} = Plug.Conn.read_body(conn)
        assert Jason.decode!(body)["name"] == "Updated Name"

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(updated))
      end)

      assert {:ok, ^updated} = Companies.update(client, id, %{name: "Updated Name"})
    end
  end

  describe "delete/2" do
    test "deletes a company", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "DELETE", "/companies/company-id", fn conn ->
        Plug.Conn.send_resp(conn, 204, "")
      end)

      assert {:ok, nil} = Companies.delete(client, "company-id")
    end
  end

  describe "stream/2" do
    test "streams all companies across multiple pages", %{bypass: bypass, client: client} do
      page1 = %{
        "results" => [company(%{"id" => "c1"}), company(%{"id" => "c2"})],
        "pageNumber" => 1,
        "pageSize" => 2,
        "totalResults" => 3
      }

      page2 = %{
        "results" => [company(%{"id" => "c3"})],
        "pageNumber" => 2,
        "pageSize" => 2,
        "totalResults" => 3
      }

      counter = :counters.new(1, [])

      Bypass.stub(bypass, "GET", "/companies", fn conn ->
        :counters.add(counter, 1, 1)
        page = if :counters.get(counter, 1) == 1, do: page1, else: page2

        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(page))
      end)

      stream = Companies.stream(client)
      items = Enum.to_list(stream)
      assert length(items) == 3
      assert Enum.map(items, & &1["id"]) == ["c1", "c2", "c3"]
    end
  end

  describe "get_access_token/2" do
    test "returns an access token", %{bypass: bypass, client: client} do
      Bypass.expect_once(bypass, "POST", "/companies/company-id/accessToken", fn conn ->
        conn
        |> Plug.Conn.put_resp_content_type("application/json")
        |> Plug.Conn.send_resp(200, Jason.encode!(%{"accessToken" => "tok_abc123"}))
      end)

      assert {:ok, %{"accessToken" => "tok_abc123"}} =
               Companies.get_access_token(client, "company-id")
    end
  end
end
