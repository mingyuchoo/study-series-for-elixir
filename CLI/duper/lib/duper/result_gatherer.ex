defmodule Duper.ResultGatherer do
  @moduledoc false
  use GenServer

  @me ResultGetherer

  # API

  def start_link(worker_count) do
    GenServer.start_link(__MODULE__, worker_count, name: @me)
  end

  def done() do
    GenServer.cast(@me, :done)
  end

  def result(path, hash) do
    GenServer.cast(@me, {:result, path, hash})
  end

  # Server

  def init(worker_count) do
    Process.send_after(self(), :kickoff, 0)
    {:ok, worker_count}
  end

  def handle_info(:kickoff, worker_count) do
    1..worker_count
    |> Enum.each(fn _ -> Duper.WorkerSupervisor.add_worker() end)

    {:noreply, worker_count}
  end

  def handle_cast(:done, _worker_count = 1) do
    report_results()
    System.halt(0)
  end

  def handle_cast(:done, worker_count) do
    {:noreply, worker_count - 1}
  end

  def handle_cast({:result, path, hash}, worker_count) do
    Duper.ResultStorage.add_hash_for(path, hash)
    {:noreply, worker_count}
  end

  defp report_results() do
    IO.puts("ResultStorage:\n")

    Duper.ResultStorage.find_duplicates()
    |> Enum.each(&IO.puts(inspect(&1)))
  end
end
