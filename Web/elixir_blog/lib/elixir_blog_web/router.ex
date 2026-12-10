defmodule ElixirBlogWeb.Router do
  use ElixirBlogWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {ElixirBlogWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  pipeline :sitemap do
    plug :accepts, ["xml"]
  end

  scope "/", ElixirBlogWeb do
    pipe_through :browser

    live "/", HomeLive, :index
    live "/posts/:slug", PostLive, :show
    live "/categories", CategoryStatsLive, :index
    live "/categories/:slug", CategoryLive, :show
  end

  scope "/", ElixirBlogWeb do
    pipe_through :sitemap

    get "/sitemap.xml", SitemapController, :index
  end

  if Application.compile_env(:elixir_blog, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: ElixirBlogWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
