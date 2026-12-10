import Config

config :auth,
  ecto_repos: [Auth.Repo]

config :auth, Auth.Mailer, adapter: Swoosh.Adapters.Local

config :productivity,
  ecto_repos: [Productivity.Repo]

config :productivity, Productivity.Mailer, adapter: Swoosh.Adapters.Local

config :playa,
  ecto_repos: [Playa.Repo]

config :playa, Playa.Mailer, adapter: Swoosh.Adapters.Local

config :playa_web,
  ecto_repos: [Playa.Repo],
  generators: [context_app: :playa]

config :playa_web, PlayaWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: PlayaWeb.ErrorHTML, json: PlayaWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Playa.PubSub,
  live_view: [signing_salt: "fc3C4DBK"]

config :esbuild,
  version: "0.25.4",
  playa_web: [
    args:
      ~w(js/app.js --bundle --target=es2017 --outdir=../priv/static/assets --external:/fonts/* --external:/images/*),
    cd: Path.expand("../apps/playa_web/assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :tailwind,
  version: "3.4.17",
  playa_web: [
    args: ~w(
      --config=tailwind.config.js
      --input=css/app.css
      --output=../priv/static/assets/app.css
    ),
    cd: Path.expand("../apps/playa_web/assets", __DIR__)
  ]

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"

config :auth, Auth.Guardian, issuer: "auth"
