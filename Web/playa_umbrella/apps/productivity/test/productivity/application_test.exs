defmodule Productivity.ApplicationTest do
  use ExUnit.Case, async: true

  alias Productivity.Application

  describe "start/2" do
    test "application module exists and implements start/2 callback" do
      assert function_exported?(Application, :start, 2)
    end

    test "start/2 returns proper supervisor spec" do
      assert Process.whereis(Productivity.Supervisor) != nil
    end

    test "required children are defined" do
      children = Supervisor.which_children(Productivity.Supervisor)

      child_modules =
        children
        |> Enum.map(fn {name, _pid, _type, _modules} -> name end)

      assert Productivity.Repo in child_modules
      assert Phoenix.PubSub.Supervisor in child_modules
      assert Productivity.Finch in child_modules
    end
  end
end
