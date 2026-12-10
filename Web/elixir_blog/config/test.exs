import Config

config :elixir_blog, ElixirBlog.Repo,
  database: Path.expand("../elixir_blog_test.db", __DIR__),
  pool_size: 5,
  pool: Ecto.Adapters.SQL.Sandbox

config :elixir_blog, ElixirBlogWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "fvb9NZ3MNbNnr1egA9+4S0j5cMTzA9pyDYlKXSB1WsFnnG3SYMqOjznAej0WYUEH",
  server: false

config :elixir_blog, ElixirBlog.Mailer, adapter: Swoosh.Adapters.Test

config :swoosh, :api_client, false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true

config :phoenix,
  sort_verified_routes_query_params: true
