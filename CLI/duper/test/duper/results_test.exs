defmodule Duper.ResultsTest do
  use ExUnit.Case
  alias Duper.ResultStorage

  setup do
    start_supervised!(ResultStorage)
    :ok
  end

  test "can add entries to the results" do
    ResultStorage.add_hash_for("path1", 123)
    ResultStorage.add_hash_for("path2", 456)
    ResultStorage.add_hash_for("path3", 123)
    ResultStorage.add_hash_for("path4", 789)
    ResultStorage.add_hash_for("path5", 456)
    ResultStorage.add_hash_for("path6", 999)

    duplicates = ResultStorage.find_duplicates()

    assert length(duplicates) == 2
    assert ~w{path3 path1} in duplicates
    assert ~w{path5 path2} in duplicates
  end
end
