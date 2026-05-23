defmodule Codat.PaginationTest do
  use ExUnit.Case, async: true

  alias Codat.Error
  alias Codat.Pagination

  describe "from_response/1" do
    test "builds a Pagination struct from a map" do
      body = %{
        "results" => [%{"id" => "1"}, %{"id" => "2"}],
        "pageNumber" => 1,
        "pageSize" => 100,
        "totalResults" => 250
      }

      page = Pagination.from_response(body)

      assert page.results == [%{"id" => "1"}, %{"id" => "2"}]
      assert page.page_number == 1
      assert page.page_size == 100
      assert page.total == 250
      assert page.has_more? == true
    end

    test "sets has_more? to false on last page" do
      body = %{
        "results" => [%{"id" => "1"}],
        "pageNumber" => 3,
        "pageSize" => 100,
        "totalResults" => 250
      }

      page = Pagination.from_response(body)
      assert page.has_more? == false
    end

    test "sets has_more? to false for single-page result" do
      body = %{
        "results" => [%{"id" => "1"}],
        "pageNumber" => 1,
        "pageSize" => 100,
        "totalResults" => 1
      }

      page = Pagination.from_response(body)
      assert page.has_more? == false
    end

    test "defaults missing fields gracefully" do
      page = Pagination.from_response(%{"results" => []})
      assert page.total == 0
      assert page.page_number == 1
      assert page.has_more? == false
    end
  end

  describe "to_params/1" do
    test "converts page options to params" do
      params = Pagination.to_params(page: 2, page_size: 50)
      assert Keyword.get(params, :pageNumber) == 2
      assert Keyword.get(params, :pageSize) == 50
    end

    test "uses defaults when options are missing" do
      params = Pagination.to_params([])
      assert Keyword.get(params, :pageNumber) == 1
      assert Keyword.get(params, :pageSize) == Pagination.default_page_size()
    end

    test "includes query param when provided" do
      params = Pagination.to_params(query: "status=Open")
      assert Keyword.get(params, :query) == "status=Open"
    end

    test "includes orderBy when provided" do
      params = Pagination.to_params(order_by: "-issueDate")
      assert Keyword.get(params, :orderBy) == "-issueDate"
    end

    test "caps page_size at 5000" do
      params = Pagination.to_params(page_size: 99_999)
      assert Keyword.get(params, :pageSize) == 5_000
    end
  end

  describe "stream/1" do
    test "streams items across multiple pages" do
      page1 = %Pagination{
        results: [%{"id" => "1"}, %{"id" => "2"}],
        page_number: 1,
        page_size: 2,
        total: 5,
        has_more?: true
      }

      page2 = %Pagination{
        results: [%{"id" => "3"}, %{"id" => "4"}],
        page_number: 2,
        page_size: 2,
        total: 5,
        has_more?: true
      }

      page3 = %Pagination{
        results: [%{"id" => "5"}],
        page_number: 3,
        page_size: 2,
        total: 5,
        has_more?: false
      }

      pages = %{1 => page1, 2 => page2, 3 => page3}

      stream = Pagination.stream(fn page -> {:ok, Map.fetch!(pages, page)} end)
      items = Enum.to_list(stream)

      assert length(items) == 5
      assert Enum.map(items, & &1["id"]) == ["1", "2", "3", "4", "5"]
    end

    test "halts gracefully on error" do
      fetch = fn
        1 ->
          {:ok,
           %Pagination{
             results: [%{"id" => "1"}],
             page_number: 1,
             page_size: 10,
             total: 5,
             has_more?: true
           }}

        _page ->
          {:error, %Error{type: :server_error}}
      end

      stream = Pagination.stream(fetch)
      items = Enum.to_list(stream)
      assert items == [%{"id" => "1"}]
    end

    test "returns empty list for empty first page" do
      fetch = fn _page ->
        {:ok,
         %Pagination{
           results: [],
           page_number: 1,
           page_size: 100,
           total: 0,
           has_more?: false
         }}
      end

      stream = Pagination.stream(fetch)
      items = Enum.to_list(stream)
      assert items == []
    end
  end
end
