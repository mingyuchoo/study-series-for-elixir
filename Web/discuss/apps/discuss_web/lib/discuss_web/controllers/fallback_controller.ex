defmodule DiscussWeb.FallbackController do
  use Phoenix.Controller, formats: [:html, :json]

  def call(conn, {:error, :not_found}) do
    conn
    |> put_status(:not_found)
    |> put_view(DiscussWeb.ErrorJSON)
    |> render("404.json")
  end

  def call(conn, {:error, :unauthorized}) do
    conn
    |> put_status(:unauthorized)
    |> put_view(DiscussWeb.ErrorJSON)
    |> render("401.json")
  end
end
