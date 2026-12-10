defmodule Sequence.Server do
  @moduledoc false
  use GenServer

  @vsn "1"

  @me __MODULE__

  @doc """
  서버를 시작합니다.
  """
  def start_link(_) do
    GenServer.start_link(@me, nil, name: @me)
  end

  @doc """
  현재 숫자를 반환하고 1 증가시킵니다.
  """
  def next_number do
    GenServer.call(@me, :next_number)
  end

  @doc """
  현재 숫자를 주어진 값만큼 증가시킵니다.
  """
  def increment_number(delta) do
    GenServer.cast(@me, {:increment_number, delta})
  end

  @impl GenServer
  def init(_) do
    {:ok, Sequence.Stash.get()}
  end

  @impl GenServer
  def handle_call(:next_number, _from, current_number) do
    {:reply, current_number, current_number + 1}
  end

  @impl GenServer
  def handle_cast({:increment_number, delta}, current_number) do
    {:noreply, current_number + delta}
  end

  @impl GenServer
  def terminate(_reason, current_number) do
    Sequence.Stash.update(current_number)
  end
end
