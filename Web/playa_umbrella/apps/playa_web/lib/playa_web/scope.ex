defmodule PlayaWeb.Scope do
  @moduledoc """
  LiveView on_mount hook that assigns the current `Productivity.Scope`.
  """
  def on_mount(:default, _params, _session, socket) do
    current_user = socket.assigns[:current_user]
    {:cont, Phoenix.Component.assign(socket, :scope, Productivity.Scope.for_user(current_user))}
  end
end
