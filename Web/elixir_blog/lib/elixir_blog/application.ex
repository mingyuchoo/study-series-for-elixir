defmodule ElixirBlog.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      ElixirBlogWeb.Telemetry,
      ElixirBlog.Repo,
      {Ecto.Migrator,
       repos: Application.fetch_env!(:elixir_blog, :ecto_repos), skip: skip_migrations?()},
      {DNSCluster, query: Application.get_env(:elixir_blog, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: ElixirBlog.PubSub},
      ElixirBlog.Blog.MarkdownCache,
      ElixirBlogWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: ElixirBlog.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    ElixirBlogWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp skip_migrations?() do
    System.get_env("RELEASE_NAME") == nil
  end
end
