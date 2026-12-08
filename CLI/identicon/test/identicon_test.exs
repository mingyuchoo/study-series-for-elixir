defmodule IdenticonTest do
  use ExUnit.Case

  test "hash_input computes 16-byte md5 list" do
    image = Identicon.hash_input("elixir")
    assert length(image.hex) == 16
  end

  test "pick_color extracts RGB tuple from hex" do
    image = %Identicon.Image{hex: [10, 20, 30, 40]}
    assert Identicon.pick_color(image).color == {10, 20, 30}
  end

  test "mirror_row mirrors rows of length 1, 2, and 3" do
    assert Identicon.mirror_row([1, 2, 3]) == [1, 2, 3, 2, 1]
    assert Identicon.mirror_row([1, 2]) == [1, 2, 2, 1, 1]
    assert Identicon.mirror_row([1]) == [1, 1, 1, 1, 1]
  end

  test "draw_image produces valid PNG binary" do
    binary =
      "elixir"
      |> Identicon.hash_input()
      |> Identicon.pick_color()
      |> Identicon.build_grid()
      |> Identicon.filter_odd_squares()
      |> Identicon.build_pixel_map()
      |> Identicon.draw_image()

    assert <<137, 80, 78, 71, 13, 10, 26, 10, _rest::binary>> = binary
  end
end
