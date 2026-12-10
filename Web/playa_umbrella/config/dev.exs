import Config

config :auth, Auth.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_dev",
  schema: "auth",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :productivity, Productivity.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_dev",
  schema: "productivity",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :playa, Playa.Repo,
  username: "postgres",
  password: "postgres",
  hostname: System.get_env("DATABASE_HOST") || "localhost",
  database: "playa_dev",
  schema: "playa",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :playa_web, PlayaWeb.Endpoint,
  http: [ip: {0, 0, 0, 0}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "aWnG5QBxL9EAEcV2qwsIpJUXYGLqw08dGIOQ623965amWTeBDH32csDkkbABJbd2",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:playa_web, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:playa_web, ~w(--watch)]}
  ]

config :playa_web, PlayaWeb.Endpoint,
  live_reload: [
    patterns: [
      ~r"priv/static/(?!uploads/).*(js|css|png|jpeg|jpg|gif|svg)$",
      ~r"priv/gettext/.*(po)$",
      ~r"lib/playa_web/(controllers|live|components)/.*(ex|heex)$"
    ]
  ]

config :playa_web, dev_routes: true

config :logger, :console, format: "[$level] $message\n"

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view, :debug_heex_annotations, true

config :swoosh, :api_client, false

config :phoenix, :stacktrace_depth, 20

config :auth, Auth.Guardian,
  secret_key: "OHRhduufN4PKSEzclxgbPXgQhd4VsYr3HtJ6M9hfpmH7DLwToqYKi+/rT+5RbnyO"
