defmodule WordleGame.MixProject do
  use Mix.Project

  def project do
    [
      app: :wordle_game,
      version: "0.1.0",
      elixir: "~> 1.20.5",
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      escript: escript()
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      lint: ["compile --warnings-as-errors", "credo"]
    ]
  end

  defp escript do
    [main_module: WordleGame.CLI]
  end
end
