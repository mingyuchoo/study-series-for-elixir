defmodule Sequence.Application do
  @moduledoc """
  Sequence 애플리케이션 시작 모듈
  """
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Sequence.Stash, Application.get_env(:sequence, :initial_number)},
      {Sequence.Server, nil}
    ]

    opts = [strategy: :rest_for_one, name: Sequence.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
