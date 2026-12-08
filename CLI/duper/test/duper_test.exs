defmodule DuperTest do
  use ExUnit.Case

  test "Duper module exposes main/1" do
    assert Code.ensure_loaded?(Duper)
    assert function_exported?(Duper, :main, 1)
  end
end
