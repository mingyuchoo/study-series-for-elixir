x = 1
{x, ^x} = {2, 1}
IO.puts(x)

key = "hello"
%{^key => value} = %{"hello" => "world"}
IO.puts(value)

greeting = "Hello"
greet = fn
  ^greeting, name -> "Hi #{name}"
  greeting, name -> "#{greeting}, #{name}"
end

IO.puts(greet.("Hello", "Choo"))
IO.puts(greet.("Monrin'", "Choo"))
IO.puts(greeting)
