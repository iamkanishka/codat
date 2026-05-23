defmodule Codat.Webhooks.EventTypes do
  @moduledoc """
  Constants for all Codat webhook event types.

  Use these constants when:
  - Configuring webhook consumers via `Codat.Platform.Webhooks.create/2`
  - Pattern-matching event types in your `Codat.Webhooks.Handler` implementation
  - Filtering events in middleware or routers

  ## Usage

      import Codat.Webhooks.EventTypes

      # When creating a webhook consumer
      Codat.Platform.Webhooks.create(client, %{
        url: "https://myapp.com/webhooks/codat",
        eventTypes: [
          @company_data_connection_status_changed,
          @invoices_write_successful
        ]
      })

      # When handling events
      def handle_event(@invoices_write_successful, payload) do
        IO.inspect(payload)
      end

  ## Wildcard

  Use `"*"` (the module attribute `@all`) to receive all event types.

  """

  # ---------------------------------------------------------------------------
  # Company & Connection Events
  # ---------------------------------------------------------------------------

  @doc "Fired when a company's data connection changes status (Linked, Deauthorized, etc.)."
  defmacro company_data_connection_status_changed,
    do: "company.dataConnectionStatusChanged"

  @doc "Fired when a new company is created."
  defmacro company_created, do: "company.created"

  @doc "Fired when a company is deleted."
  defmacro company_deleted, do: "company.deleted"

  # ---------------------------------------------------------------------------
  # Data Sync Events
  # ---------------------------------------------------------------------------

  @doc "Fired when a data sync completes for any data type."
  defmacro data_sync_complete, do: "data.sync.complete"

  @doc "Fired when a data sync status changes."
  defmacro data_sync_status_changed_to_error, do: "data.sync.statusChangedToError"

  @doc "Fired when a push (write) operation completes."
  defmacro push_operation_status_changed, do: "push.operation.statusChanged"

  @doc "Fired when a data connection status changes."
  defmacro data_connection_status_changed, do: "dataConnectionStatusChanged"

  # ---------------------------------------------------------------------------
  # Rate Limit Events
  # ---------------------------------------------------------------------------

  @doc "Fired when your client is approaching the rate limit."
  defmacro client_rate_limit_approaching, do: "client.rateLimit.approaching"

  @doc "Fired when your client has been rate limited."
  defmacro client_rate_limit_reached, do: "client.rateLimit.reached"

  @doc "Fired when your rate limit has reset."
  defmacro client_rate_limit_reset, do: "client.rateLimit.reset"

  # ---------------------------------------------------------------------------
  # Accounting — Invoices
  # ---------------------------------------------------------------------------
  defmacro invoices_write_successful, do: "invoices.write.successful"
  defmacro invoices_write_unsuccessful, do: "invoices.write.unsuccessful"
  defmacro invoices_dataset_data_changed, do: "invoices.datasetDataChanged"
  defmacro invoices_dataset_status_changed_to_error, do: "invoices.dataset.statusChangedToError"

  # ---------------------------------------------------------------------------
  # Accounting — Bills
  # ---------------------------------------------------------------------------
  defmacro bills_write_successful, do: "bills.write.successful"
  defmacro bills_write_unsuccessful, do: "bills.write.unsuccessful"
  defmacro bills_dataset_data_changed, do: "bills.datasetDataChanged"

  # ---------------------------------------------------------------------------
  # Accounting — Customers
  # ---------------------------------------------------------------------------
  defmacro customers_write_successful, do: "customers.write.successful"
  defmacro customers_write_unsuccessful, do: "customers.write.unsuccessful"
  defmacro customers_dataset_data_changed, do: "customers.datasetDataChanged"

  # ---------------------------------------------------------------------------
  # Accounting — Suppliers
  # ---------------------------------------------------------------------------
  defmacro suppliers_write_successful, do: "suppliers.write.successful"
  defmacro suppliers_write_unsuccessful, do: "suppliers.write.unsuccessful"
  defmacro suppliers_dataset_data_changed, do: "suppliers.datasetDataChanged"

  # ---------------------------------------------------------------------------
  # Accounting — Payments
  # ---------------------------------------------------------------------------
  defmacro payments_write_successful, do: "payments.write.successful"
  defmacro payments_write_unsuccessful, do: "payments.write.unsuccessful"

  # ---------------------------------------------------------------------------
  # Accounting — Bill Payments
  # ---------------------------------------------------------------------------
  defmacro bill_payments_write_successful, do: "billPayments.write.successful"
  defmacro bill_payments_write_unsuccessful, do: "billPayments.write.unsuccessful"

  # ---------------------------------------------------------------------------
  # Accounting — Credit Notes
  # ---------------------------------------------------------------------------
  defmacro credit_notes_write_successful, do: "creditNotes.write.successful"
  defmacro credit_notes_write_unsuccessful, do: "creditNotes.write.unsuccessful"

  # ---------------------------------------------------------------------------
  # Accounting — Journal Entries
  # ---------------------------------------------------------------------------
  defmacro journal_entries_write_successful, do: "journalEntries.write.successful"
  defmacro journal_entries_write_unsuccessful, do: "journalEntries.write.unsuccessful"

  # ---------------------------------------------------------------------------
  # Accounting — Accounts
  # ---------------------------------------------------------------------------
  defmacro accounts_write_successful, do: "accounts.write.successful"
  defmacro accounts_write_unsuccessful, do: "accounts.write.unsuccessful"
  defmacro accounts_dataset_data_changed, do: "accounts.datasetDataChanged"

  # ---------------------------------------------------------------------------
  # Bank Feeds
  # ---------------------------------------------------------------------------
  defmacro bank_feed_source_account_connected, do: "bankFeed.sourceAccount.connected"
  defmacro bank_feed_account_mapping_updated, do: "bankFeed.accountMapping.updated"
  defmacro bank_transactions_write_successful, do: "bankTransactions.write.successful"
  defmacro bank_transactions_write_unsuccessful, do: "bankTransactions.write.unsuccessful"

  # ---------------------------------------------------------------------------
  # Expenses
  # ---------------------------------------------------------------------------
  defmacro expenses_sync_successful, do: "expenses.sync.successful"
  defmacro expenses_sync_failed, do: "expenses.sync.failed"

  # ---------------------------------------------------------------------------
  # Wildcard
  # ---------------------------------------------------------------------------
  defmacro all, do: "*"

  # ---------------------------------------------------------------------------
  # Runtime helpers (for when you can't use macros)
  # ---------------------------------------------------------------------------

  @all_types [
    "company.dataConnectionStatusChanged",
    "company.created",
    "company.deleted",
    "data.sync.complete",
    "data.sync.statusChangedToError",
    "push.operation.statusChanged",
    "dataConnectionStatusChanged",
    "client.rateLimit.approaching",
    "client.rateLimit.reached",
    "client.rateLimit.reset",
    "invoices.write.successful",
    "invoices.write.unsuccessful",
    "invoices.datasetDataChanged",
    "invoices.dataset.statusChangedToError",
    "bills.write.successful",
    "bills.write.unsuccessful",
    "bills.datasetDataChanged",
    "customers.write.successful",
    "customers.write.unsuccessful",
    "customers.datasetDataChanged",
    "suppliers.write.successful",
    "suppliers.write.unsuccessful",
    "suppliers.datasetDataChanged",
    "payments.write.successful",
    "payments.write.unsuccessful",
    "billPayments.write.successful",
    "billPayments.write.unsuccessful",
    "creditNotes.write.successful",
    "creditNotes.write.unsuccessful",
    "journalEntries.write.successful",
    "journalEntries.write.unsuccessful",
    "accounts.write.successful",
    "accounts.write.unsuccessful",
    "accounts.datasetDataChanged",
    "bankFeed.sourceAccount.connected",
    "bankFeed.accountMapping.updated",
    "bankTransactions.write.successful",
    "bankTransactions.write.unsuccessful",
    "expenses.sync.successful",
    "expenses.sync.failed"
  ]

  @doc """
  Returns a list of all known Codat event type strings.
  """
  @spec all_types() :: [String.t()]
  def all_types, do: @all_types

  @doc """
  Returns `true` if the given string is a recognized Codat event type.
  """
  @spec valid?(String.t()) :: boolean()
  def valid?(type) when is_binary(type), do: type in @all_types
  def valid?(_type), do: false
end
