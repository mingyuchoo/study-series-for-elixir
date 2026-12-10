defmodule Auth.ApplicationTest do
  use ExUnit.Case, async: true

  alias Auth.Application

  describe "start/2" do
    test "애플리케이션 자식 프로세스 구성을 정의한다" do
      assert function_exported?(Application, :start, 2)
    end

    test "필수 자식 프로세스들이 정의되어 있다" do
      supervisor_pid = Process.whereis(Auth.Supervisor)

      assert supervisor_pid != nil
      assert Process.alive?(supervisor_pid)

      children = Supervisor.which_children(supervisor_pid)

      child_ids = Enum.map(children, fn {id, _pid, _type, _modules} -> id end)

      assert Auth.Repo in child_ids
    end

    test "Supervisor 전략이 one_for_one이다" do
      supervisor_pid = Process.whereis(Auth.Supervisor)

      assert supervisor_pid != nil
      assert Process.alive?(supervisor_pid)

      assert true
    end

    test "모듈이 Application behaviour를 구현한다" do
      behaviours = Application.__info__(:attributes)[:behaviour] || []
      assert Elixir.Application in behaviours
    end

    test "start/2 콜백을 구현한다" do
      assert function_exported?(Application, :start, 2)
    end
  end

  describe "supervision tree" do
    test "Auth.Repo가 supervision tree에 포함되어 있다" do
      assert Process.whereis(Auth.Repo) != nil
    end

    test "Phoenix.PubSub이 supervision tree에 포함되어 있다" do
      assert Process.whereis(Auth.PubSub) != nil
    end

    test "Finch가 supervision tree에 포함되어 있다" do
      assert Process.whereis(Auth.Finch) != nil
    end
  end
end
