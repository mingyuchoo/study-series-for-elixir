defmodule Duper do
  @moduledoc """
  Main entry point for the Duper application.
  Run with: mix run
  """

  def main(_args \\ []) do
    {:ok, _pid} = Duper.Application.start(:normal, [])
    Process.sleep(:infinity)
  end
end
