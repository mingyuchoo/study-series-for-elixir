import Config

watchers =
  if System.get_env("ELIXIR_GUI_TODO_NO_WATCHERS") in ["1", "true", "TRUE"] do
    []
  else
    [
      esbuild: {Esbuild, :install_and_run, [:elixir_gui_todo, ~w(--sourcemap=inline --watch)]},
      tailwind: {Tailwind, :install_and_run, [:elixir_gui_todo, ~w(--watch)]}
    ]
  end

config :elixir_gui_todo, ElixirGuiTodo.Repo,
  database: Path.expand("../data/elixir_gui_todo_dev.db", __DIR__),
  pool_size: 5,
  stacktrace: true,
  show_sensitive_data_on_connection_error: true

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "KkjTnIrnxxWvF4NteTJehFrIqy7a+Ad2KcKngCoEQrqkkh0aWkg7efv96JEiFszE",
  watchers: watchers

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
  live_reload: [
    web_console_logger: true,
    patterns: [
      ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
      ~r"priv/gettext/.*\.po$"E,
      ~r"lib/elixir_gui_todo_web/router\.ex$"E,
      ~r"lib/elixir_gui_todo_web/(controllers|live|components)/.*\.(ex|heex)$"E
    ]
  ]

config :elixir_gui_todo, dev_routes: true

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

config :phoenix_live_reload,
  dirs: [
    "priv/static",
    "priv/gettext",
    "lib/elixir_gui_todo_web"
  ],
  backend: :fs_poll
