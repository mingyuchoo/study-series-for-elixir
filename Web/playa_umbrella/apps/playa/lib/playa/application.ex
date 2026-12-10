defmodule Playa.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Playa.Repo,
      {DNSCluster, query: Application.get_env(:playa, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Playa.PubSub},
      {Finch, name: Playa.Finch}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Playa.Supervisor)
  end
end
