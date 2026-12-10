import Config

config :elixir_blog, ElixirBlogWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

config :elixir_blog, ElixirBlogWeb.Endpoint,
  force_ssl: [rewrite_on: [:x_forwarded_proto]],
  exclude: [
    hosts: ["localhost", "127.0.0.1"]
  ]

config :swoosh, api_client: Swoosh.ApiClient.Req

config :swoosh, local: false

config :logger, level: :info
