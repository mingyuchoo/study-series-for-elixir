import Config

config :elixir_blog, ElixirBlog.Repo,
  database: Path.expand("../elixir_blog_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :elixir_blog, ElixirBlogWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "9BEFUmb4NFYbwyXdnTcbMsnIlfQ3iFS3lU109Qv/LVUeh28VN1xP9QPB2oXvV3E1",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:elixir_blog, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:elixir_blog, ~w(--watch)]}
  ]

config :elixir_blog, ElixirBlogWeb.Endpoint,
  live_reload: [
    web_console_logger: true,
    patterns: [
      ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
      ~r"priv/gettext/.*\.po$"E,
      ~r"lib/elixir_blog_web/router\.ex$"E,
      ~r"lib/elixir_blog_web/(controllers|live|components)/.*\.(ex|heex)$"E
    ]
  ]

config :elixir_blog, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

config :swoosh, :api_client, false
