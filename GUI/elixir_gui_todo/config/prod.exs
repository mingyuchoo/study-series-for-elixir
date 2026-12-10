import Config

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

config :elixir_gui_todo, ElixirGuiTodoWeb.Endpoint, force_ssl: false

config :logger, level: :info
