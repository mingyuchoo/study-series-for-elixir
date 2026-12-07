defmodule ElixirBlogWeb.PageControllerTest do
  use ElixirBlogWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Elixir 블로그"
  end
end
