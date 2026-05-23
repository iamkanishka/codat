import Config

config :codat,
  # Base API URL — override in environment configs if needed (e.g. sandbox)
  base_url: "https://api.codat.io",

  # Default HTTP timeouts (milliseconds)
  http_timeout: 30_000,
  http_connect_timeout: 5_000,

  # Connection pool settings (Finch)
  pool_size: 10,
  pool_count: 1,

  # Retry policy
  max_retries: 3,
  retry_base_delay: 500,
  retry_max_delay: 10_000,

  # Rate limit: how long to wait on 429 before retrying (ms)
  rate_limit_retry_delay: 60_000,

  # JSON library
  json_library: Jason

import_config "#{config_env()}.exs"
