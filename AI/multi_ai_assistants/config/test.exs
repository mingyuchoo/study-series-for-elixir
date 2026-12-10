import Config

config :core, Core.Repo,
  database: Path.expand("../apps/core/priv/test.db", __DIR__),
  pool: Ecto.Adapters.SQL.Sandbox

config :web, WebWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base:
    "test_secret_key_base_must_be_at_least_64_bytes_long_for_security_purposes_here",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime
