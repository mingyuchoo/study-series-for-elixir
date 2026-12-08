defmodule SequenceTest do
  use ExUnit.Case

  test "next_number returns sequential numbers and increment_number advances state" do
    first = Sequence.next_number()
    assert Sequence.next_number() == first + 1

    assert :ok == Sequence.increment_number(10)
    assert Sequence.next_number() == first + 12
  end

  test "stash updates and retrieves stored value" do
    original = Sequence.Stash.get()
    on_exit(fn -> Sequence.Stash.update(original) end)

    Sequence.Stash.update(999)
    assert Sequence.Stash.get() == 999
  end
end
