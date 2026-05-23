defmodule Codat.Application do
  @moduledoc "OTP Application module for the Codat client."

  use Application

  @impl Application
  def start(_type, _args) do
    config = Codat.Config.new()

    children = [
      finch_spec(config),
      {Task.Supervisor, name: Codat.TaskSupervisor}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Codat.Supervisor)
  end

  defp finch_spec(%Codat.Config{} = config) do
    {Finch,
     name: config.finch_name,
     pools: %{
       config.base_url => [size: config.pool_size, count: config.pool_count],
       :default => [size: config.pool_size, count: config.pool_count]
     }}
  end
end
