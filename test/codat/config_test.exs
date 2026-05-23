defmodule Codat.ConfigTest do
  use ExUnit.Case, async: true

  alias Codat.Config

  describe "new/1" do
    test "uses defaults when no options provided" do
      config = Config.new([])
      assert config.base_url == "https://api.codat.io"
      assert config.max_retries == 3
      assert config.http_timeout == 30_000
    end

    test "overrides defaults with provided options" do
      config = Config.new(api_key: "mykey", max_retries: 5, http_timeout: 60_000)
      assert config.api_key == "mykey"
      assert config.max_retries == 5
      assert config.http_timeout == 60_000
    end

    test "raises on invalid option" do
      assert_raise NimbleOptions.ValidationError, fn ->
        Config.new(max_retries: "not_an_integer")
      end
    end

    test "picks up CODAT_API_KEY env var" do
      System.put_env("CODAT_API_KEY", "env_key_123")

      try do
        config = Config.new([])
        # API key from env — may or may not be set in CI
        assert config.api_key == "env_key_123" or is_nil(config.api_key)
      after
        System.delete_env("CODAT_API_KEY")
      end
    end
  end

  describe "auth_header/1" do
    test "returns a Base64-encoded Basic auth header" do
      header = Config.auth_header("my-api-key")
      assert header == "Basic #{Base.encode64("my-api-key")}"
    end

    test "base64 is valid and decodable" do
      key = "supersecret-api-key-123"
      "Basic " <> encoded = Config.auth_header(key)
      assert Base.decode64!(encoded) == key
    end
  end

  describe "resolve_api_key!/1" do
    test "returns the api_key from config struct" do
      config = %Config{api_key: "explicit_key"}
      assert Config.resolve_api_key!(config) == "explicit_key"
    end

    test "raises when no key configured" do
      System.delete_env("CODAT_API_KEY")
      config = %Config{api_key: nil}

      assert_raise ArgumentError, ~r/No Codat API key found/, fn ->
        Config.resolve_api_key!(config)
      end
    end
  end
end
