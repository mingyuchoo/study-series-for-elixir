import Config

if System.get_env("PHX_SERVER") || ElixirGuiTodo.DesktopPaths.enabled?() do
  config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint, server: true
end

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
  http: [
    ip:
      if(ElixirGuiTodo.DesktopPaths.enabled?(),
        do: {127, 0, 0, 1},
        else: {0, 0, 0, 0, 0, 0, 0, 0}
      ),
    port: String.to_integer(System.get_env("PORT", "4000"))
  ]

if config_env() == :prod do
  database_path =
    if ElixirGuiTodo.DesktopPaths.enabled?() do
      ElixirGuiTodo.DesktopPaths.database_path()
    else
      System.get_env("DATABASE_PATH")
    end ||
      raise """
      environment variable DATABASE_PATH is missing.
      For example: /etc/elixir_gui_todo/elixir_gui_todo.db
      """

  config :elixir_gui_todo, ElixirGuiTodo.Repo,
    database: database_path,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "5")

  secret_key_base =
    if ElixirGuiTodo.DesktopPaths.enabled?() do
      ElixirGuiTodo.DesktopPaths.secret_key_base()
    else
      System.get_env("SECRET_KEY_BASE")
    end ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :elixir_gui_todo, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
    url: [
      host: if(ElixirGuiTodo.DesktopPaths.enabled?(), do: "127.0.0.1", else: host),
      port: String.to_integer(System.get_env("PORT", "4000")),
      scheme: if(ElixirGuiTodo.DesktopPaths.enabled?(), do: "http", else: "https")
    ],
    http: [
      ip:
        if(ElixirGuiTodo.DesktopPaths.enabled?(),
          do: {127, 0, 0, 1},
          else: {0, 0, 0, 0, 0, 0, 0, 0}
        ),
      port: String.to_integer(System.get_env("PORT", "4000"))
    ],
    secret_key_base: secret_key_base

end
