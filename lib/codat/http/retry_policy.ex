defmodule Codat.HTTP.RetryPolicy do
  @moduledoc false
  # Internal: exponential-backoff-with-jitter delay calculation.

  alias Codat.Config

  @spec backoff_delay(Config.t(), non_neg_integer()) :: pos_integer()
  def backoff_delay(%Config{retry_base_delay: base, retry_max_delay: max_delay}, attempt) do
    upper = min(max_delay, base * Integer.pow(2, attempt))
    :rand.uniform(upper)
  end
end
