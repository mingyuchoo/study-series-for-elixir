defmodule Sequence.MixProject do
  use Mix.Project

  def project do
    [
      app: :sequence,
      version: "0.1.0",
      elixir: "~> 1.20.5",
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps()
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      mod: {Sequence.Application, []},
      registered: [Sequence.Server],
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:ex_doc, "~> 0.31", only: :dev, runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
      # OTP 27에서는 mix release를 사용하는 것이 권장됨
      # {:distillery, "~> 2.1", runtime: false}
    ]
  end

  defp aliases do
    [
      lint: ["compile --warnings-as-errors", "credo"]
    ]
  end
end
