~c/2 + 7 = #{2 + 7}/ |> IO.inspect()

~C/2 + 7 = #{2 + 7}/ |> IO.inspect()

re = ~r/elixir/

"Elixir" =~ re

"elixir" =~ re

re = ~r/elixir/i

"Elixir" =~ re

"elixir" =~ re

string = "100_000_000"
Regex.split(~r/_/, string) |> IO.inspect()

~s/welcome to elixir #{String.downcase("SCHOOL")}/ |> IO.puts()

~S/wlecome to elixir #{String.downcase "SCHOOL"}/ |> IO.puts()

~w/i love #{~c"e"}lixir school/ |> IO.inspect()

~W/i love #{'e'}lixir school/ |> IO.inspect()

defmodule MySigils do
  def sigil_x(string, []), do: String.upcase(string)
end
