defmodule Sequence do
  @moduledoc """
  Sequence 애플리케이션 메인 모듈
  """

  @doc """
  애플리케이션 시작 지점
  mix run -e Sequence.main 명령어로 실행 가능
  """
  def main(args \\ []) do
    IO.puts("Sequence 애플리케이션이 시작되었습니다.")
    IO.puts("현재 숫자: #{Sequence.Server.next_number()}")

    Sequence.Server.increment_number(10)
    IO.puts("10 증가 후 숫자: #{Sequence.Server.next_number()}")

    case args do
      [increment_str | _] ->
        case Integer.parse(increment_str) do
          {increment, _} ->
            Sequence.Server.increment_number(increment)
            IO.puts("#{increment} 증가 후 숫자: #{Sequence.Server.next_number()}")

          :error ->
            IO.puts("유효한 숫자를 입력해주세요.")
        end

      [] ->
        :ok
    end

    Process.sleep(:infinity)
  end

  @doc """
  현재 숫자를 반환하고 1 증가시킵니다.
  """
  def next_number do
    Sequence.Server.next_number()
  end

  @doc """
  현재 숫자를 주어진 값만큼 증가시킵니다.
  """
  def increment_number(delta) do
    Sequence.Server.increment_number(delta)
  end
end
