import Config

config :playa_web, PlayaWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json",
  server: true

config :swoosh, :api_client, Playa.Finch

config :swoosh, local: false

config :logger, level: :info
