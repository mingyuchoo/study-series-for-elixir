defmodule Auth.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Auth.Repo,
      {DNSCluster, query: Application.get_env(:auth, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Auth.PubSub},
      {Finch, name: Auth.Finch}
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Auth.Supervisor)
  end
end
