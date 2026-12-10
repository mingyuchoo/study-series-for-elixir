import Config

config :web, WebWeb.Endpoint, cache_static_manifest: "priv/static/cache_manifest.json"

config :logger, level: :info

config :web, WebWeb.Endpoint, server: true
