defmodule Playa.Umbrella.MixProject do
  use Mix.Project

  def project do
    [
      apps_path: "apps",
      version: "0.1.0",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      releases: [
        playa_umbrella: [
          applications: [
            auth: :permanent,
            playa: :permanent,
            playa_web: :permanent,
            productivity: :permanent
          ]
        ]
      ]
    ]
  end

  defp deps do
    [
      {:phoenix_live_view, ">= 0.0.0"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp aliases do
    [
      setup: ["cmd mix setup"],
      lint: ["compile --warnings-as-errors", "credo"]
    ]
  end
end
