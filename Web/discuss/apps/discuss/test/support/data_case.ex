defmodule Discuss.DataCase do
  @moduledoc """
  데이터 계층 및 Ecto 스키마 테스트를 위한 공용 테스트 케이스.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      alias Discuss.Repo
      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import Discuss.DataCase
    end
  end

  setup tags do
    Discuss.DataCase.setup_sandbox(tags)
    :ok
  end

  def setup_sandbox(tags) do
    pid = Ecto.Adapters.SQL.Sandbox.start_owner!(Discuss.Repo, shared: not tags[:async])
    on_exit(fn -> Ecto.Adapters.SQL.Sandbox.stop_owner(pid) end)
  end

  def errors_on(changeset) do
    Ecto.Changeset.traverse_errors(changeset, fn {message, opts} ->
      Regex.replace(~r"%{(\w+)}", message, fn _, key ->
        opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
      end)
    end)
  end
end
