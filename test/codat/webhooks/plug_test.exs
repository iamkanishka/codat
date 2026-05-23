defmodule Codat.Webhooks.PlugTest do
  use ExUnit.Case, async: true

  alias Plug.Conn

  defmodule TestHandler do
    @behaviour Codat.Webhooks.Handler

    def handle_event("invoices.write.successful", payload, _metadata) do
      send(self(), {:event, "invoices.write.successful", payload})
      :ok
    end

    def handle_event("trigger.error", _payload, _metadata), do: {:error, :intentional}
    def handle_event("trigger.retry", _payload, _metadata), do: {:retry, :need_retry}
    def handle_event("trigger.exception", _payload, _metadata), do: raise(RuntimeError, "boom")
    def handle_event(_event_type, _payload, _metadata), do: :ok
  end

  @secret "whsec_#{Base.encode64(:crypto.strong_rand_bytes(32))}"

  # ---------------------------------------------------------------------------
  # Helpers
  # ---------------------------------------------------------------------------

  defp sign(body) do
    now = System.system_time(:second)
    msg_id = "msg_#{:rand.uniform(999_999)}"
    raw_key = @secret |> String.replace_prefix("whsec_", "") |> Base.decode64!()
    sig_bytes = :crypto.mac(:hmac, :sha256, raw_key, "#{msg_id}.#{now}.#{body}")
    sig = Base.encode64(sig_bytes)

    [
      {"svix-id", msg_id},
      {"svix-timestamp", to_string(now)},
      {"svix-signature", "v1,#{sig}"}
    ]
  end

  defp signed_conn(body) do
    %Conn{
      method: "POST",
      request_path: "/webhooks/codat",
      req_headers: sign(body),
      private: %{raw_body: body},
      resp_headers: [],
      resp_body: nil,
      status: nil,
      state: :unset,
      halted: false,
      adapter: {Plug.MissingAdapter, nil},
      query_string: ""
    }
  end

  defp tampered_conn(original_body, tampered_body) do
    %Conn{
      method: "POST",
      request_path: "/webhooks/codat",
      req_headers: sign(original_body),
      private: %{raw_body: tampered_body},
      resp_headers: [],
      resp_body: nil,
      status: nil,
      state: :unset,
      halted: false,
      adapter: {Plug.MissingAdapter, nil},
      query_string: ""
    }
  end

  defp bad_sig_conn(body) do
    wrong_key = :crypto.strong_rand_bytes(32)
    now = System.system_time(:second)
    msg_id = "msg_bad"
    sig_bytes = :crypto.mac(:hmac, :sha256, wrong_key, "#{msg_id}.#{now}.#{body}")
    sig = Base.encode64(sig_bytes)

    headers = [
      {"svix-id", msg_id},
      {"svix-timestamp", to_string(now)},
      {"svix-signature", "v1,#{sig}"}
    ]

    %Conn{
      method: "POST",
      request_path: "/webhooks/codat",
      req_headers: headers,
      private: %{raw_body: body},
      resp_headers: [],
      resp_body: nil,
      status: nil,
      state: :unset,
      halted: false,
      adapter: {Plug.MissingAdapter, nil},
      query_string: ""
    }
  end

  defp no_sig_conn(body) do
    %Conn{
      method: "POST",
      request_path: "/webhooks/codat",
      req_headers: [{"content-type", "application/json"}],
      private: %{raw_body: body},
      resp_headers: [],
      resp_body: nil,
      status: nil,
      state: :unset,
      halted: false,
      adapter: {Plug.MissingAdapter, nil},
      query_string: ""
    }
  end

  defp call_plug(conn, opts \\ []) do
    config = Codat.Webhooks.Plug.init([secret: @secret, handler: TestHandler] ++ opts)
    Codat.Webhooks.Plug.call(conn, config)
  end

  # ---------------------------------------------------------------------------
  # Tests — init/1
  # ---------------------------------------------------------------------------

  describe "init/1" do
    test "raises when :secret is missing" do
      assert_raise KeyError, fn -> Codat.Webhooks.Plug.init(handler: TestHandler) end
    end

    test "raises when :handler is missing" do
      assert_raise KeyError, fn -> Codat.Webhooks.Plug.init(secret: @secret) end
    end

    test "accepts valid options and sets defaults" do
      config = Codat.Webhooks.Plug.init(secret: @secret, handler: TestHandler, tolerance: 60)
      assert config.secret == @secret
      assert config.handler == TestHandler
      assert config.tolerance == 60
      assert config.halt_on_error == false
    end
  end

  # ---------------------------------------------------------------------------
  # Tests — successful dispatch
  # ---------------------------------------------------------------------------

  describe "call/2 — successful dispatch" do
    test "dispatches a valid event and returns 200" do
      payload = %{
        "eventType" => "invoices.write.successful",
        "companyId" => "co-1",
        "data" => %{}
      }

      conn = payload |> Jason.encode!() |> signed_conn() |> call_plug()

      assert conn.status == 200
      assert conn.halted
      assert_received {:event, "invoices.write.successful", ^payload}
    end

    test "returns 200 for catch-all unhandled event" do
      conn =
        %{"eventType" => "unknown.event", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug()

      assert conn.status == 200
    end

    test "returns 200 on {:error, reason} when halt_on_error is false" do
      conn =
        %{"eventType" => "trigger.error", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug()

      assert conn.status == 200
    end

    test "returns 500 on {:error, reason} when halt_on_error is true" do
      conn =
        %{"eventType" => "trigger.error", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug(halt_on_error: true)

      assert conn.status == 500
    end

    test "returns 500 when handler requests retry" do
      conn =
        %{"eventType" => "trigger.retry", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug()

      assert conn.status == 500
    end

    test "returns 200 on handler exception without crashing" do
      conn =
        %{"eventType" => "trigger.exception", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug()

      assert conn.status == 200
    end
  end

  # ---------------------------------------------------------------------------
  # Tests — signature verification failures
  # ---------------------------------------------------------------------------

  describe "call/2 — signature verification failures" do
    test "returns 401 for invalid signature" do
      body = Jason.encode!(%{"eventType" => "test"})
      conn = body |> bad_sig_conn() |> call_plug()
      assert conn.status == 401
    end

    test "returns 401 for tampered body" do
      original = Jason.encode!(%{"eventType" => "test", "amount" => 100})
      tampered = Jason.encode!(%{"eventType" => "test", "amount" => 9999})
      tampered_conn_result = tampered_conn(original, tampered)
      conn = call_plug(tampered_conn_result)
      assert conn.status == 401
    end

    test "returns 401 for expired timestamp" do
      payload = Jason.encode!(%{"eventType" => "test"})
      very_old = System.system_time(:second) - 600
      msg_id = "msg_expired"
      raw_key = @secret |> String.replace_prefix("whsec_", "") |> Base.decode64!()
      sig_bytes = :crypto.mac(:hmac, :sha256, raw_key, "#{msg_id}.#{very_old}.#{payload}")
      sig = Base.encode64(sig_bytes)

      old_headers = [
        {"svix-id", msg_id},
        {"svix-timestamp", to_string(very_old)},
        {"svix-signature", ~s(v1,#{sig})}
      ]

      conn = %Conn{
        method: "POST",
        request_path: "/webhooks/codat",
        req_headers: old_headers,
        private: %{raw_body: payload},
        resp_headers: [],
        resp_body: nil,
        status: nil,
        state: :unset,
        halted: false,
        adapter: {Plug.MissingAdapter, nil},
        query_string: ""
      }

      assert call_plug(conn).status == 401
    end

    test "returns 400 for missing signature headers" do
      conn = ~s({"eventType":"test"}) |> no_sig_conn() |> call_plug()
      assert conn.status == 400
    end
  end

  # ---------------------------------------------------------------------------
  # Tests — path filtering
  # ---------------------------------------------------------------------------

  describe "call/2 — path filtering" do
    test "skips request when path does not match" do
      conn =
        %{"eventType" => "test", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> Map.put(:request_path, "/other/path")
        |> call_plug(path: "/webhooks/codat")

      refute conn.halted
      assert is_nil(conn.status)
    end

    test "processes request when path matches" do
      conn =
        %{"eventType" => "test", "companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug(path: "/webhooks/codat")

      assert conn.status == 200
      assert conn.halted
    end
  end

  # ---------------------------------------------------------------------------
  # Tests — invalid body
  # ---------------------------------------------------------------------------

  describe "call/2 — invalid body" do
    test "returns 400 for non-JSON body" do
      conn = "not-json" |> signed_conn() |> call_plug()
      assert conn.status == 400
    end

    test "returns 400 when eventType field is missing" do
      conn =
        %{"companyId" => "co-1"}
        |> Jason.encode!()
        |> signed_conn()
        |> call_plug()

      assert conn.status == 400
    end
  end
end
