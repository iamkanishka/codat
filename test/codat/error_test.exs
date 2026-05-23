defmodule Codat.ErrorTest do
  use ExUnit.Case, async: true

  alias Codat.Error

  describe "from_response/1" do
    test "maps 400 to :bad_request" do
      error = Error.from_response(%{status: 400, body: %{"message" => "Bad input"}, headers: []})
      assert error.type == :bad_request
      assert error.status_code == 400
      assert error.message == "Bad input"
    end

    test "maps 401 to :unauthorized" do
      error = Error.from_response(%{status: 401, body: %{}, headers: []})
      assert error.type == :unauthorized
    end

    test "maps 402 to :payment_required" do
      error = Error.from_response(%{status: 402, body: %{}, headers: []})
      assert error.type == :payment_required
    end

    test "maps 403 to :forbidden" do
      error = Error.from_response(%{status: 403, body: %{}, headers: []})
      assert error.type == :forbidden
    end

    test "maps 404 to :not_found" do
      error = Error.from_response(%{status: 404, body: %{}, headers: []})
      assert error.type == :not_found
    end

    test "maps 409 to :conflict" do
      error = Error.from_response(%{status: 409, body: %{}, headers: []})
      assert error.type == :conflict
    end

    test "maps 429 to :rate_limited" do
      error = Error.from_response(%{status: 429, body: %{}, headers: []})
      assert error.type == :rate_limited
    end

    test "maps 500 to :server_error" do
      error = Error.from_response(%{status: 500, body: %{}, headers: []})
      assert error.type == :server_error
    end

    test "maps 503 to :service_unavailable" do
      error = Error.from_response(%{status: 503, body: %{}, headers: []})
      assert error.type == :service_unavailable
    end

    test "maps 502 to :server_error (generic 5xx)" do
      error = Error.from_response(%{status: 502, body: %{}, headers: []})
      assert error.type == :server_error
    end

    test "extracts correlationId from response body" do
      body = %{"correlationId" => "corr_abc123", "message" => "Error"}
      error = Error.from_response(%{status: 500, body: body, headers: []})
      assert error.correlation_id == "corr_abc123"
    end

    test "extracts message from response body" do
      body = %{"message" => "Company not found"}
      error = Error.from_response(%{status: 404, body: body, headers: []})
      assert error.message == "Company not found"
    end

    test "extracts message from 'error' field as fallback" do
      body = %{"error" => "Unauthorized access"}
      error = Error.from_response(%{status: 401, body: body, headers: []})
      assert error.message == "Unauthorized access"
    end

    test "extracts retry-after header in milliseconds" do
      headers = [{"retry-after", "30"}]
      error = Error.from_response(%{status: 429, body: %{}, headers: headers})
      assert error.retry_after == 30_000
    end

    test "handles missing retry-after gracefully" do
      error = Error.from_response(%{status: 429, body: %{}, headers: []})
      assert is_nil(error.retry_after)
    end

    test "stores full body map in :detail" do
      body = %{"message" => "err", "extra" => "data"}
      error = Error.from_response(%{status: 400, body: body, headers: []})
      assert error.detail == body
    end
  end

  describe "from_exception/1" do
    test "maps timeout exception to :timeout" do
      exc = %Mint.TransportError{reason: :timeout}
      error = Error.from_exception(exc)
      assert error.type == :timeout
      assert error.message =~ "timed out"
    end

    test "maps connection refused to :network_error" do
      exc = %Mint.TransportError{reason: :econnrefused}
      error = Error.from_exception(exc)
      assert error.type == :network_error
      assert error.message =~ "refused"
    end

    test "maps DNS failure to :network_error" do
      exc = %Mint.TransportError{reason: :nxdomain}
      error = Error.from_exception(exc)
      assert error.type == :network_error
    end

    test "maps unknown exception to :network_error with message" do
      exc = %RuntimeError{message: "something went wrong"}
      error = Error.from_exception(exc)
      assert error.type == :network_error
      assert error.message =~ "something went wrong"
    end
  end

  describe "retryable?/1" do
    test "rate_limited is retryable" do
      assert Error.retryable?(%Error{type: :rate_limited})
    end

    test "server_error is retryable" do
      assert Error.retryable?(%Error{type: :server_error})
    end

    test "service_unavailable is retryable" do
      assert Error.retryable?(%Error{type: :service_unavailable})
    end

    test "timeout is retryable" do
      assert Error.retryable?(%Error{type: :timeout})
    end

    test "network_error is retryable" do
      assert Error.retryable?(%Error{type: :network_error})
    end

    test "unauthorized is not retryable" do
      refute Error.retryable?(%Error{type: :unauthorized})
    end

    test "not_found is not retryable" do
      refute Error.retryable?(%Error{type: :not_found})
    end

    test "bad_request is not retryable" do
      refute Error.retryable?(%Error{type: :bad_request})
    end

    test "forbidden is not retryable" do
      refute Error.retryable?(%Error{type: :forbidden})
    end
  end

  describe "message/1" do
    test "formats error type and message" do
      error = %Error{type: :not_found, status_code: 404, message: "Company not found"}
      msg = Error.message(error)
      assert msg =~ "not_found"
      assert msg =~ "404"
      assert msg =~ "Company not found"
    end

    test "includes correlation_id when present" do
      error = %Error{type: :server_error, status_code: 500, correlation_id: "corr_xyz"}
      msg = Error.message(error)
      assert msg =~ "corr_xyz"
    end

    test "works without optional fields" do
      error = %Error{type: :network_error}
      msg = Error.message(error)
      assert msg =~ "network_error"
    end
  end

  describe "String.Chars implementation" do
    test "to_string converts error to message string" do
      error = %Error{type: :unauthorized, status_code: 401, message: "Invalid key"}
      assert to_string(error) =~ "unauthorized"
    end
  end
end
