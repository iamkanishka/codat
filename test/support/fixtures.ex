defmodule Codat.Test.Fixtures do
  @moduledoc "Shared test fixtures for the Codat client test suite."

  # ---------------------------------------------------------------------------
  # Company
  # ---------------------------------------------------------------------------

  def company(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "3d5a8e00-d83a-411e-afdd-647a866a3c50",
        "name" => "Acme Corp",
        "description" => "A test company",
        "redirect" => "https://link.codat.io/link?companyId=3d5a8e00",
        "status" => "Active",
        "created" => "2024-01-01T00:00:00Z",
        "createdByUserName" => "test@example.com",
        "lastSync" => "2024-01-15T10:00:00Z",
        "tags" => %{"tenant_id" => "t_123"}
      },
      overrides
    )
  end

  def company_list(count \\ 2) do
    %{
      "results" =>
        Enum.map(1..count, fn i ->
          company(%{"id" => "company-#{i}", "name" => "Company #{i}"})
        end),
      "pageNumber" => 1,
      "pageSize" => 100,
      "totalResults" => count
    }
  end

  # ---------------------------------------------------------------------------
  # Connection
  # ---------------------------------------------------------------------------

  def connection(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "4f0c33b0-e9a0-4d32-8c64-b4cba32ee1d9",
        "integrationId" => "gbol",
        "integrationKey" => "gbol",
        "sourceId" => "35b92968-9851-4095-ad60-395c95cbcba4",
        "platformName" => "QuickBooks Online",
        "linkUrl" => "https://link.codat.io/link?connectionId=4f0c33b0",
        "status" => "Linked",
        "lastSync" => "2024-01-15T10:00:00Z",
        "created" => "2024-01-01T00:00:00Z",
        "sourceType" => "Accounting"
      },
      overrides
    )
  end

  def connection_list(count \\ 2) do
    %{
      "results" => Enum.map(1..count, fn i -> connection(%{"id" => "conn-#{i}"}) end),
      "pageNumber" => 1,
      "pageSize" => 100,
      "totalResults" => count
    }
  end

  # ---------------------------------------------------------------------------
  # Push Operation
  # ---------------------------------------------------------------------------

  def push_operation(overrides \\ %{}) do
    Map.merge(
      %{
        "pushOperationKey" => "b888078e-4aef-4c58-a9e8-c38d32b5e2d2",
        "companyId" => "3d5a8e00-d83a-411e-afdd-647a866a3c50",
        "dataConnectionId" => "4f0c33b0-e9a0-4d32-8c64-b4cba32ee1d9",
        "dataType" => "invoices",
        "status" => "Pending",
        "requestedOnUtc" => "2024-01-15T10:00:00Z",
        "completedOnUtc" => nil,
        "validation" => %{"errors" => [], "warnings" => []},
        "changes" => []
      },
      overrides
    )
  end

  def completed_push_operation(overrides \\ %{}) do
    push_operation(
      Map.merge(
        %{
          "status" => "Success",
          "completedOnUtc" => "2024-01-15T10:00:05Z",
          "data" => %{"id" => "invoice-abc123"}
        },
        overrides
      )
    )
  end

  def failed_push_operation(overrides \\ %{}) do
    push_operation(
      Map.merge(
        %{
          "status" => "Failed",
          "completedOnUtc" => "2024-01-15T10:00:05Z",
          "errorMessage" => "The invoice could not be created: invalid account reference",
          "validation" => %{
            "errors" => [%{"field" => "accountRef.id", "message" => "Account not found"}],
            "warnings" => []
          }
        },
        overrides
      )
    )
  end

  # ---------------------------------------------------------------------------
  # Invoice
  # ---------------------------------------------------------------------------

  def invoice(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "invoice-001",
        "invoiceNumber" => "INV-001",
        "status" => "Open",
        "issueDate" => "2024-01-01T00:00:00Z",
        "dueDate" => "2024-02-01T00:00:00Z",
        "currency" => "GBP",
        "totalAmount" => 1180.0,
        "amountDue" => 1180.0,
        "subTotal" => 1000.0,
        "taxAmount" => 180.0,
        "customerRef" => %{"id" => "customer-001", "companyName" => "Customer Corp"},
        "lineItems" => [
          %{
            "description" => "Consulting services",
            "quantity" => 1.0,
            "unitAmount" => 1000.0,
            "subTotal" => 1000.0,
            "taxAmount" => 180.0,
            "totalAmount" => 1180.0
          }
        ]
      },
      overrides
    )
  end

  def invoice_list(count \\ 3) do
    %{
      "results" => Enum.map(1..count, fn i -> invoice(%{"id" => "invoice-#{i}"}) end),
      "pageNumber" => 1,
      "pageSize" => 100,
      "totalResults" => count
    }
  end

  # ---------------------------------------------------------------------------
  # API Key
  # ---------------------------------------------------------------------------

  def api_key(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "key-001",
        "name" => "Production",
        "keyFragment" => "abc1...",
        "createdDate" => "2024-01-01T00:00:00Z",
        "createdByUserId" => "user-001"
      },
      overrides
    )
  end

  # ---------------------------------------------------------------------------
  # Webhook consumer
  # ---------------------------------------------------------------------------

  def webhook_consumer(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "webhook-001",
        "name" => "Production Webhook",
        "url" => "https://myapp.com/webhooks/codat",
        "status" => "Active",
        "eventTypes" => ["*"],
        "createdDate" => "2024-01-01T00:00:00Z"
      },
      overrides
    )
  end

  # ---------------------------------------------------------------------------
  # Webhook payload
  # ---------------------------------------------------------------------------

  def webhook_payload(overrides \\ %{}) do
    Map.merge(
      %{
        "id" => "evt_001",
        "eventType" => "invoices.write.successful",
        "generatedDate" => "2024-01-15T10:00:00Z",
        "companyId" => "3d5a8e00-d83a-411e-afdd-647a866a3c50",
        "data" => %{
          "dataType" => "invoices",
          "pushOperationKey" => "b888078e-4aef-4c58-a9e8-c38d32b5e2d2",
          "dataConnectionId" => "4f0c33b0-e9a0-4d32-8c64-b4cba32ee1d9"
        }
      },
      overrides
    )
  end

  # ---------------------------------------------------------------------------
  # Paginated response builder
  # ---------------------------------------------------------------------------

  def paginated(results, opts \\ []) do
    page = Keyword.get(opts, :page, 1)
    page_size = Keyword.get(opts, :page_size, 100)
    total = Keyword.get(opts, :total, length(results))

    %{
      "results" => results,
      "pageNumber" => page,
      "pageSize" => page_size,
      "totalResults" => total
    }
  end

  # ---------------------------------------------------------------------------
  # Error response
  # ---------------------------------------------------------------------------

  def error_response(status, message, overrides \\ %{}) do
    Map.merge(
      %{
        "status" => status,
        "message" => message,
        "correlationId" => "corr_#{:rand.uniform(999_999)}"
      },
      overrides
    )
  end
end
