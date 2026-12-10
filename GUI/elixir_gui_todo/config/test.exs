import Config

config :elixir_gui_todo, ElixirGuiTodo.Repo,
  database: Path.expand("../data/elixir_gui_todo_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "TQiN1n5yylq/0SYzG3obOOZNUFjYuBpQX4P0jk5w/5c+9rfUe8wafVkjPMhPiGLv",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :phoenix,
  sort_verified_routes_query_params: true
