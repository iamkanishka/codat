defmodule Codat.Webhooks.Dispatcher do
  @moduledoc """
  Routes Codat webhook events to multiple handlers based on event type patterns.

  ## Example

      defmodule MyApp.CodatWebhooks do
        use Codat.Webhooks.Dispatcher

        on ["invoices.write.successful", "invoices.write.unsuccessful"],
           to: MyApp.InvoiceSyncHandler

        on ~r/^billPayments\\.write\\./,
           to: MyApp.BillingHandler

        on :all, to: MyApp.AuditLogHandler
      end

  Use as the `:handler` in `Codat.Webhooks.Plug`:

      forward "/webhooks/codat", Codat.Webhooks.Plug,
        secret: "whsec_...",
        handler: MyApp.CodatWebhooks
  """

  defmacro __using__(_opts) do
    quote do
      @behaviour Codat.Webhooks.Handler
      Module.register_attribute(__MODULE__, :_dispatch_routes, accumulate: true)
      import Codat.Webhooks.Dispatcher, only: [on: 2]
      @before_compile Codat.Webhooks.Dispatcher
    end
  end

  @doc """
  Registers a route mapping event type(s) to a handler module.

  - String — exact match
  - List — match any element
  - Regex — pattern match
  - `:all` — catch-all fallback
  """
  defmacro on(pattern, to: handler) do
    quote do
      @_dispatch_routes {unquote(Macro.escape(pattern)), unquote(handler)}
    end
  end

  defmacro __before_compile__(env) do
    routes = env.module |> Module.get_attribute(:_dispatch_routes) |> Enum.reverse()
    clauses = Enum.map(routes, fn {pattern, handler} -> build_clause(pattern, handler) end)

    default_clause =
      quote do
        def handle_event(_event_type, _payload, _metadata), do: :ok
      end

    quote do
      @impl Codat.Webhooks.Handler
      unquote_splicing(clauses)
      unquote(default_clause)
    end
  end

  defp build_clause(:all, handler) do
    quote do
      def handle_event(event_type, payload, metadata) do
        unquote(handler).handle_event(event_type, payload, metadata)
      end
    end
  end

  defp build_clause(pattern, handler) when is_binary(pattern) do
    quote do
      def handle_event(unquote(pattern) = event_type, payload, metadata) do
        unquote(handler).handle_event(event_type, payload, metadata)
      end
    end
  end

  defp build_clause(patterns, handler) when is_list(patterns) do
    clauses =
      Enum.map(patterns, fn pattern ->
        quote do
          def handle_event(unquote(pattern) = event_type, payload, metadata) do
            unquote(handler).handle_event(event_type, payload, metadata)
          end
        end
      end)

    quote do: (unquote_splicing(clauses))
  end

  defp build_clause(%Regex{} = regex, handler) do
    quote do
      def handle_event(event_type, payload, metadata) when is_binary(event_type) do
        if Regex.match?(unquote(Macro.escape(regex)), event_type) do
          unquote(handler).handle_event(event_type, payload, metadata)
        else
          :ok
        end
      end
    end
  end
end
