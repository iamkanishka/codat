import Config

config :codat,
  base_url: "http://localhost",
  http_timeout: 5_000,
  http_connect_timeout: 1_000,
  max_retries: 0,
  pool_size: 1

config :logger, level: :warning
