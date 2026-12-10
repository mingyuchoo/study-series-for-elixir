import Config

config :auth, Auth.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_test#{System.get_env("MIX_TEST_PARTITION")}",
  schema: "auth",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :productivity, Productivity.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_test#{System.get_env("MIX_TEST_PARTITION")}",
  schema: "productivity",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :bcrypt_elixir, :log_rounds, 1

config :playa, Playa.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_test#{System.get_env("MIX_TEST_PARTITION")}",
  schema: "playa",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :playa_web, PlayaWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "KzGHQU/qCUMe7RitH7NClXdBNC5Cay4y76Gk9CBMXZIba3Y+bfxYqFM4gA9CsPtT",
  server: false

config :logger, level: :warning

config :playa, Playa.Mailer, adapter: Swoosh.Adapters.Test

config :swoosh, :api_client, false

config :phoenix, :plug_init_mode, :runtime

config :auth, Auth.Guardian,
  secret_key: "test_secret_key_for_guardian_in_test_environment_do_not_use_in_production"
