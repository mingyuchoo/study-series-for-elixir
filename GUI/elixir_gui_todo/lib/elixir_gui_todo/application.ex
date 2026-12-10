defmodule ElixirGuiTodo.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      ElixirGuiTodoWeb.Telemetry,
      ElixirGuiTodo.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:elixir_gui_todo, :ecto_repos), skip: skip_migrations?()},
      {DNSCluster, query: Application.get_env(:elixir_gui_todo, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: ElixirGuiTodo.PubSub},
      ElixirGuiTodoWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: ElixirGuiTodo.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    ElixirGuiTodoWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp skip_migrations?() do
    System.get_env("RELEASE_NAME") == nil
  end
end
