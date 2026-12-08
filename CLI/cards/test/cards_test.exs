defmodule CardsTest do
  use ExUnit.Case

  test "create_deck returns 40 cards" do
    deck = Cards.create_deck()
    assert length(deck) == 40
    assert Cards.contains?(deck, "Ace of Spades")
  end

  test "deal splits the deck into a hand and remainder" do
    deck = Cards.create_deck()
    {hand, rest} = Cards.deal(deck, 5)

    assert length(hand) == 5
    assert length(rest) == 35
  end

  test "create_hand returns a shuffled hand and remaining deck" do
    {hand, rest} = Cards.create_hand(5)

    assert length(hand) == 5
    assert length(rest) == 35
  end

  test "save and load round-trip a deck" do
    deck = Cards.create_deck()
    path = Path.join(System.tmp_dir!(), "cards_test_#{System.unique_integer([:positive])}")
    on_exit(fn -> File.rm(path) end)

    assert :ok == Cards.save(deck, path)
    assert Cards.load(path) == deck
    assert Cards.load(path <> "_missing") == "That file does not exist"
  end
end
