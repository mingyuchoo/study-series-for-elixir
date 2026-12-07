defmodule Auth.GuardianPipelineMaybe do
  @moduledoc """
  Guardian Plug pipeline that optionally verifies and loads an authenticated user.
  """
  use Guardian.Plug.Pipeline,
    otp_app: :auth,
    module: Auth.Guardian,
    error_handler: Auth.GuardianErrorHandler

  plug(Guardian.Plug.VerifySession)
  plug(Guardian.Plug.VerifyHeader, scheme: "Bearer")
  plug(Guardian.Plug.LoadResource, allow_blank: true)
end
