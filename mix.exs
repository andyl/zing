defmodule Zing.MixProject do
  use Mix.Project

  @version "0.1.0"
  def project do
    [
      app: :zing,
      version: @version,
      elixir: "~> 1.19",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      consolidate_protocols: Mix.env() != :dev
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:usage_rules, "~> 0.1", only: [:dev]},
      {:term_ui, github: "andyl/term_ui", branch: "package-files"},
      {:xpc, [only: [:dev, :test], path: "/home/aleak/src/App/xpc", override: true]},
      {:git_ops, "~> 2.0", only: [:dev, :test], runtime: false},
      {:sourceror, "~> 1.8", only: [:dev, :test]},
      {:ash, "~> 3.0"},
      {:igniter, "~> 0.6", only: [:dev, :test]}
    ]
  end
end
