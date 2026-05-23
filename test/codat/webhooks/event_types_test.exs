defmodule Codat.Webhooks.EventTypesTest do
  use ExUnit.Case, async: true

  alias Codat.Webhooks.EventTypes

  describe "all_types/0" do
    test "returns a non-empty list of strings" do
      types = EventTypes.all_types()
      assert is_list(types)
      refute Enum.empty?(types)
      assert Enum.all?(types, &is_binary/1)
    end

    test "includes key event types" do
      types = EventTypes.all_types()
      assert "invoices.write.successful" in types
      assert "invoices.write.unsuccessful" in types
      assert "bills.write.successful" in types
      assert "company.dataConnectionStatusChanged" in types
      assert "data.sync.complete" in types
      assert "client.rateLimit.reached" in types
      assert "expenses.sync.successful" in types
      assert "bankTransactions.write.successful" in types
    end
  end

  describe "valid?/1" do
    test "returns true for known event types" do
      assert EventTypes.valid?("invoices.write.successful")
      assert EventTypes.valid?("data.sync.complete")
      assert EventTypes.valid?("expenses.sync.failed")
    end

    test "returns false for unknown event types" do
      refute EventTypes.valid?("unknown.event")
      refute EventTypes.valid?("")
      refute EventTypes.valid?("invoices.write.unknown_status")
    end

    test "returns false for non-string inputs" do
      refute EventTypes.valid?(nil)
      refute EventTypes.valid?(123)
      refute EventTypes.valid?(:atom)
    end
  end

  describe "macros" do
    test "macros expand to the correct string values" do
      require EventTypes

      assert EventTypes.invoices_write_successful() == "invoices.write.successful"
      assert EventTypes.invoices_write_unsuccessful() == "invoices.write.unsuccessful"
      assert EventTypes.bills_write_successful() == "bills.write.successful"
      assert EventTypes.data_sync_complete() == "data.sync.complete"

      assert EventTypes.company_data_connection_status_changed() ==
               "company.dataConnectionStatusChanged"

      assert EventTypes.client_rate_limit_reached() == "client.rateLimit.reached"
      assert EventTypes.expenses_sync_successful() == "expenses.sync.successful"
      assert EventTypes.all() == "*"
    end
  end
end
