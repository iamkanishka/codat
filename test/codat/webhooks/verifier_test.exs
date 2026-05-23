defmodule Codat.Webhooks.VerifierTest do
  use ExUnit.Case, async: true

  alias Codat.Webhooks.VerificationError
  alias Codat.Webhooks.Verifier

  defp make_secret do
    32 |> :crypto.strong_rand_bytes() |> Base.encode64() |> then(&"whsec_#{&1}")
  end

  defp raw_key(secret) do
    secret |> String.replace_prefix("whsec_", "") |> Base.decode64!()
  end

  defp sign(secret, msg_id, timestamp, payload) do
    "#{msg_id}.#{timestamp}.#{payload}"
    |> then(&:crypto.mac(:hmac, :sha256, raw_key(secret), &1))
    |> Base.encode64()
  end

  defp build_signed(secret, payload, opts \\ []) do
    msg_id = Keyword.get(opts, :msg_id, "msg_#{:rand.uniform(999_999)}")
    now = Keyword.get(opts, :now, System.system_time(:second))
    ts = Keyword.get(opts, :timestamp, now)
    sig = sign(secret, msg_id, ts, payload)

    headers = [
      {"svix-id", msg_id},
      {"svix-timestamp", to_string(ts)},
      {"svix-signature", "v1,#{sig}"}
    ]

    {headers, now}
  end

  # ---------------------------------------------------------------------------
  # Success cases
  # ---------------------------------------------------------------------------

  describe "verify/4 — success" do
    test "verifies a valid signed payload" do
      secret = make_secret()
      payload = ~s({"eventType":"invoices.write.successful"})
      {headers, now} = build_signed(secret, payload)
      assert :ok = Verifier.verify(secret, payload, headers, now: now)
    end

    test "accepts headers as a map" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      {headers, now} = build_signed(secret, payload)
      assert :ok = Verifier.verify(secret, payload, Map.new(headers), now: now)
    end

    test "accepts headers as a list of tuples" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      {headers, now} = build_signed(secret, payload)
      assert :ok = Verifier.verify(secret, payload, headers, now: now)
    end

    test "verifies timestamp within tolerance window" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      {headers, _now} = build_signed(secret, payload, timestamp: now - 240, now: now)
      assert :ok = Verifier.verify(secret, payload, headers, now: now)
    end

    test "accepts multiple signatures for key rotation" do
      secret = make_secret()
      old_secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      msg_id = "msg_rotation"

      new_sig = sign(secret, msg_id, now, payload)
      old_sig = sign(old_secret, msg_id, now, payload)

      headers = [
        {"svix-id", msg_id},
        {"svix-timestamp", to_string(now)},
        {"svix-signature", "v1,#{old_sig} v1,#{new_sig}"}
      ]

      assert :ok = Verifier.verify(secret, payload, headers, now: now)
    end
  end

  # ---------------------------------------------------------------------------
  # Missing headers
  # ---------------------------------------------------------------------------

  describe "verify/4 — missing headers" do
    test "returns :missing_headers when svix-id is absent" do
      secret = make_secret()
      now = System.system_time(:second)
      headers = [{"svix-timestamp", to_string(now)}, {"svix-signature", "v1,abc"}]
      assert {:error, :missing_headers} = Verifier.verify(secret, "{}", headers, now: now)
    end

    test "returns :missing_headers when svix-timestamp is absent" do
      secret = make_secret()
      now = System.system_time(:second)
      headers = [{"svix-id", "msg_001"}, {"svix-signature", "v1,abc"}]
      assert {:error, :missing_headers} = Verifier.verify(secret, "{}", headers, now: now)
    end

    test "returns :missing_headers when svix-signature is absent" do
      secret = make_secret()
      now = System.system_time(:second)
      headers = [{"svix-id", "msg_001"}, {"svix-timestamp", to_string(now)}]
      assert {:error, :missing_headers} = Verifier.verify(secret, "{}", headers, now: now)
    end

    test "returns :missing_headers for empty header list" do
      assert {:error, :missing_headers} = Verifier.verify(make_secret(), "{}", [], now: 0)
    end
  end

  # ---------------------------------------------------------------------------
  # Invalid signature
  # ---------------------------------------------------------------------------

  describe "verify/4 — invalid signature" do
    test "returns :invalid_signature for tampered body" do
      secret = make_secret()
      {headers, now} = build_signed(secret, ~s({"amount":100}))

      assert {:error, :invalid_signature} =
               Verifier.verify(secret, ~s({"amount":9999}), headers, now: now)
    end

    test "returns :invalid_signature for wrong secret" do
      right = make_secret()
      wrong = make_secret()
      payload = ~s({"eventType":"test"})
      {headers, now} = build_signed(right, payload)
      assert {:error, :invalid_signature} = Verifier.verify(wrong, payload, headers, now: now)
    end

    test "returns :invalid_signature for malformed signature" do
      secret = make_secret()
      now = System.system_time(:second)

      headers = [
        {"svix-id", "msg_001"},
        {"svix-timestamp", to_string(now)},
        {"svix-signature", "v1,not-valid-base64!!!"}
      ]

      assert {:error, :invalid_signature} = Verifier.verify(secret, "{}", headers, now: now)
    end
  end

  # ---------------------------------------------------------------------------
  # Expiry / replay protection
  # ---------------------------------------------------------------------------

  describe "verify/4 — expiry" do
    test "returns :expired when timestamp exceeds default tolerance" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      {headers, _now} = build_signed(secret, payload, timestamp: now - 360, now: now)
      assert {:error, :expired} = Verifier.verify(secret, payload, headers, now: now)
    end

    test "respects custom tolerance" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      {headers, _now} = build_signed(secret, payload, timestamp: now - 90, now: now)

      assert {:error, :expired} =
               Verifier.verify(secret, payload, headers, now: now, tolerance: 60)

      assert :ok = Verifier.verify(secret, payload, headers, now: now, tolerance: 120)
    end

    test "rejects future timestamps beyond tolerance" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      {headers, _now} = build_signed(secret, payload, timestamp: now + 360, now: now)
      assert {:error, :expired} = Verifier.verify(secret, payload, headers, now: now)
    end
  end

  # ---------------------------------------------------------------------------
  # verify!/4
  # ---------------------------------------------------------------------------

  describe "verify!/4" do
    test "returns :ok on valid payload" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      {headers, now} = build_signed(secret, payload)
      assert :ok = Verifier.verify!(secret, payload, headers, now: now)
    end

    test "raises VerificationError on invalid signature" do
      right = make_secret()
      wrong = make_secret()
      payload = ~s({"eventType":"test"})
      {headers, now} = build_signed(right, payload)

      assert_raise VerificationError, ~r/Webhook verification failed/, fn ->
        Verifier.verify!(wrong, payload, headers, now: now)
      end
    end

    test "raised error carries :reason field" do
      secret = make_secret()
      now = System.system_time(:second)

      headers = [
        {"svix-id", "msg_001"},
        {"svix-timestamp", to_string(now)},
        {"svix-signature", "v1,badsig=="}
      ]

      exc =
        assert_raise VerificationError, fn ->
          Verifier.verify!(secret, "{}", headers, now: now)
        end

      assert exc.reason == :invalid_signature
    end
  end

  # ---------------------------------------------------------------------------
  # Alternate header names
  # ---------------------------------------------------------------------------

  describe "verify/4 — alternate header names" do
    test "accepts webhook-id, webhook-timestamp, webhook-signature" do
      secret = make_secret()
      payload = ~s({"eventType":"test"})
      now = System.system_time(:second)
      msg_id = "msg_alt"
      sig = sign(secret, msg_id, now, payload)

      headers = [
        {"webhook-id", msg_id},
        {"webhook-timestamp", to_string(now)},
        {"webhook-signature", "v1,#{sig}"}
      ]

      assert :ok = Verifier.verify(secret, payload, headers, now: now)
    end
  end
end
