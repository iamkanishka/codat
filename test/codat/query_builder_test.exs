defmodule Codat.QueryBuilderTest do
  use ExUnit.Case, async: true
  doctest Codat.QueryBuilder

  alias Codat.QueryBuilder

  describe "where/3" do
    test "creates a simple equality query" do
      query = QueryBuilder.where("status", :eq, "Open")
      assert QueryBuilder.to_query_string(query) == "status=Open"
    end

    test "creates a greater-than query" do
      query = QueryBuilder.where("amountDue", :gt, 100)
      assert QueryBuilder.to_query_string(query) == "amountDue>100"
    end

    test "creates a less-than-or-equal query" do
      query = QueryBuilder.where("amount", :lte, 500.0)
      assert QueryBuilder.to_query_string(query) == "amount<=500.0"
    end

    test "creates a not-equal query" do
      query = QueryBuilder.where("status", :neq, "Void")
      assert QueryBuilder.to_query_string(query) == "status!=Void"
    end

    test "creates a contains query" do
      query = QueryBuilder.where("companyName", :contains, "Acme")
      assert QueryBuilder.to_query_string(query) == "companyName~Acme"
    end

    test "raises on unknown operator" do
      assert_raise ArgumentError, ~r/Unknown Codat query operator/, fn ->
        QueryBuilder.where("status", :like, "Open")
      end
    end

    test "handles boolean values" do
      query = QueryBuilder.where("active", :eq, true)
      assert QueryBuilder.to_query_string(query) == "active=true"
    end

    test "handles nil values" do
      query = QueryBuilder.where("deletedDate", :eq, nil)
      assert QueryBuilder.to_query_string(query) == "deletedDate=null"
    end
  end

  describe "and_where/4" do
    test "appends an AND clause" do
      query = QueryBuilder.where("status", :eq, "Open")

      result =
        query
        |> QueryBuilder.and_where("amountDue", :gt, 0)
        |> QueryBuilder.to_query_string()

      assert result == "status=Open&&amountDue>0"
    end

    test "chains multiple AND clauses" do
      query = QueryBuilder.where("status", :eq, "Open")

      result =
        query
        |> QueryBuilder.and_where("amountDue", :gt, 0)
        |> QueryBuilder.and_where("currency", :eq, "GBP")
        |> QueryBuilder.to_query_string()

      assert result == "status=Open&&amountDue>0&&currency=GBP"
    end
  end

  describe "or_where/4" do
    test "appends an OR clause" do
      query = QueryBuilder.where("status", :eq, "Open")

      result =
        query
        |> QueryBuilder.or_where("status", :eq, "Submitted")
        |> QueryBuilder.to_query_string()

      assert result == "status=Open||status=Submitted"
    end

    test "mixes AND and OR clauses" do
      query = QueryBuilder.where("status", :eq, "Open")

      result =
        query
        |> QueryBuilder.and_where("currency", :eq, "GBP")
        |> QueryBuilder.or_where("status", :eq, "PartiallyPaid")
        |> QueryBuilder.to_query_string()

      assert result == "status=Open&&currency=GBP||status=PartiallyPaid"
    end
  end

  describe "from_map/1" do
    test "converts a keyword list to a query string" do
      result = QueryBuilder.from_map(status: "Open", currency: "GBP")
      assert result == "status=Open&&currency=GBP"
    end

    test "converts a map to a query string" do
      result = QueryBuilder.from_map(%{"status" => "Open"})
      assert result == "status=Open"
    end

    test "returns empty string for empty input" do
      assert QueryBuilder.from_map([]) == ""
    end
  end

  describe "operators/0" do
    test "returns all supported operators" do
      ops = QueryBuilder.operators()
      assert :eq in ops
      assert :neq in ops
      assert :gt in ops
      assert :gte in ops
      assert :lt in ops
      assert :lte in ops
      assert :contains in ops
    end
  end
end
