defmodule Codat.Webhooks.DispatcherTest do
  use ExUnit.Case, async: true

  # ---------------------------------------------------------------------------
  # Test handlers
  # ---------------------------------------------------------------------------

  defmodule InvoiceHandler do
    @behaviour Codat.Webhooks.Handler
    def handle_event(event_type, payload, _metadata) do
      send(self(), {:invoice_handler, event_type, payload})
      :ok
    end
  end

  defmodule BillHandler do
    @behaviour Codat.Webhooks.Handler
    def handle_event(event_type, payload, _metadata) do
      send(self(), {:bill_handler, event_type, payload})
      :ok
    end
  end

  defmodule FallbackHandler do
    @behaviour Codat.Webhooks.Handler
    def handle_event(event_type, payload, _metadata) do
      send(self(), {:fallback_handler, event_type, payload})
      :ok
    end
  end

  defmodule ErrorHandler do
    @behaviour Codat.Webhooks.Handler
    def handle_event(_event_type, _payload, _metadata), do: {:error, :oops}
  end

  # ---------------------------------------------------------------------------
  # Test dispatchers
  # ---------------------------------------------------------------------------

  defmodule MyDispatcher do
    use Codat.Webhooks.Dispatcher

    on("invoices.write.successful", to: InvoiceHandler)
    on("invoices.write.unsuccessful", to: InvoiceHandler)
    on(["bills.write.successful", "bills.write.unsuccessful"], to: BillHandler)
    on(~r/^client\.rateLimit\./, to: FallbackHandler)
    on(:all, to: FallbackHandler)
  end

  defmodule ErrorDispatcher do
    use Codat.Webhooks.Dispatcher

    on("trigger.error", to: ErrorHandler)
    on(:all, to: FallbackHandler)
  end

  @meta %{message_id: "msg_001", timestamp: 1_705_312_200, attempt_number: 1}

  # ---------------------------------------------------------------------------
  # Tests
  # ---------------------------------------------------------------------------

  describe "exact string routing" do
    test "routes invoices.write.successful to InvoiceHandler" do
      payload = %{"companyId" => "co-1"}
      MyDispatcher.handle_event("invoices.write.successful", payload, @meta)
      assert_received {:invoice_handler, "invoices.write.successful", ^payload}
    end

    test "routes invoices.write.unsuccessful to InvoiceHandler" do
      payload = %{"companyId" => "co-2"}
      MyDispatcher.handle_event("invoices.write.unsuccessful", payload, @meta)
      assert_received {:invoice_handler, "invoices.write.unsuccessful", ^payload}
    end
  end

  describe "list routing" do
    test "routes bills.write.successful to BillHandler" do
      payload = %{"companyId" => "co-3"}
      MyDispatcher.handle_event("bills.write.successful", payload, @meta)
      assert_received {:bill_handler, "bills.write.successful", ^payload}
    end

    test "routes bills.write.unsuccessful to BillHandler" do
      payload = %{"companyId" => "co-4"}
      MyDispatcher.handle_event("bills.write.unsuccessful", payload, @meta)
      assert_received {:bill_handler, "bills.write.unsuccessful", ^payload}
    end
  end

  describe "regex routing" do
    test "routes client.rateLimit.reached to FallbackHandler via regex" do
      payload = %{"companyId" => "co-5"}
      MyDispatcher.handle_event("client.rateLimit.reached", payload, @meta)
      assert_received {:fallback_handler, "client.rateLimit.reached", ^payload}
    end

    test "routes client.rateLimit.approaching to FallbackHandler via regex" do
      payload = %{"companyId" => "co-6"}
      MyDispatcher.handle_event("client.rateLimit.approaching", payload, @meta)
      assert_received {:fallback_handler, "client.rateLimit.approaching", ^payload}
    end
  end

  describe "catch-all routing" do
    test "routes unknown events to fallback handler" do
      payload = %{"companyId" => "co-7"}
      MyDispatcher.handle_event("some.unknown.event", payload, @meta)
      assert_received {:fallback_handler, "some.unknown.event", ^payload}
    end
  end

  describe "error propagation" do
    test "propagates {:error, reason} from handler" do
      result = ErrorDispatcher.handle_event("trigger.error", %{}, @meta)
      assert result == {:error, :oops}
    end

    test "catch-all still fires for unmatched events" do
      payload = %{"companyId" => "co-9"}
      ErrorDispatcher.handle_event("other.event", payload, @meta)
      assert_received {:fallback_handler, "other.event", ^payload}
    end
  end

  describe "behaviour compliance" do
    test "MyDispatcher exports handle_event/3" do
      assert function_exported?(MyDispatcher, :handle_event, 3)
    end
  end
end
