defmodule Productivity.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Productivity.Repo,
      {DNSCluster, query: Application.get_env(:productivity, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Productivity.PubSub},
      {Finch, name: Productivity.Finch}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Productivity.Supervisor)
  end
end
