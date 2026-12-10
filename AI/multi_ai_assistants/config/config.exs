import Config

config :core,
  ecto_repos: [Core.Repo]

config :core, Core.Repo,
  database: Path.expand("../apps/core/priv/multi_ai_assistants.db", __DIR__),
  pool_size: 5,
  show_sensitive_data_on_connection_error: true

config :core,
  azure_openai_endpoint: System.get_env("AZURE_OPENAI_ENDPOINT"),
  azure_openai_api_key: System.get_env("AZURE_OPENAI_API_KEY"),
  azure_openai_api_version: System.get_env("AZURE_OPENAI_API_VERSION", "2024-12-01-preview"),
  azure_openai_deployment: System.get_env("AZURE_OPENAI_DEPLOYMENT", "gpt-5-mini"),
  workspace_dir: Path.expand("../workspace", __DIR__)

config :web,
  generators: [context_app: :core]

config :web, WebWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: WebWeb.ErrorHTML, json: WebWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Web.PubSub,
  live_view: [signing_salt: "multi_ai_assistants_secret"]

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

config :mime, :extensions, %{"log" => "text/plain"}

config :esbuild,
  version: "0.28.2",
  web: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../apps/web/assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :tailwind,
  version: "4.3.3",
  web: [
    args: ~w(
      --input=css/app.css
      --output=../priv/static/assets/css/app.css
    ),
    cd: Path.expand("../apps/web/assets", __DIR__)
  ]

import_config "#{config_env()}.exs"
