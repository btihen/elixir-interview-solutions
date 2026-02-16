defmodule OrderProcessing.MixProject do
  use Mix.Project

  def project do
    [
      app: :order_processing,
      version: "0.1.0",
      elixir: "~> 1.14",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      usage_rules: usage_rules()
    ]
  end

  defp usage_rules do
    [
      file: "AGENTS.md",
      usage_rules: :all
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {OrderProcessing.Application, []}
    ]
  end

  defp deps do
    [
      {:jason, "~> 1.4"},
      {:usage_rules, "~> 1.0", only: [:dev, :test], runtime: false},
      {:igniter, "~> 0.6", only: [:dev, :test], runtime: false},
      {:sobelow, "~> 0.13", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end
end
