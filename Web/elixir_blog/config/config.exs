
import Config

config :elixir_blog,
  ecto_repos: [ElixirBlog.Repo],
  generators: [timestamp_type: :utc_datetime]

config :elixir_blog, ElixirBlogWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: ElixirBlogWeb.ErrorHTML, json: ElixirBlogWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: ElixirBlog.PubSub,
  live_view: [signing_salt: "Q1A2Estx"]

config :elixir_blog, ElixirBlog.Mailer, adapter: Swoosh.Adapters.Local

config :esbuild,
  version: "0.25.4",
  elixir_blog: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

config :tailwind,
  version: "4.3.3",
  elixir_blog: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__)
  ]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

config :elixir_blog, ElixirBlogWeb.Gettext,
  default_locale: "ko",
  locales: ~w(ko en)

import_config "#{config_env()}.exs"
