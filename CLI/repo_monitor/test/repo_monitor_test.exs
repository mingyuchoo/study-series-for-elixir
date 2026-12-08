defmodule RepoMonitorTest do
  use ExUnit.Case

  test "default configuration is present" do
    assert is_binary(Application.fetch_env!(:repo_monitor, :repo_path))
    assert is_binary(Application.fetch_env!(:repo_monitor, :build_command))
  end

  test "worker modules expose child_spec/1" do
    assert %{id: RepoMonitor.GitBuilder} = RepoMonitor.GitBuilder.child_spec({".", "echo ok"})
    assert %{id: RepoMonitor.GitFetcher} = RepoMonitor.GitFetcher.child_spec(".")
  end
end
