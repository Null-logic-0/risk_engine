defmodule RiskEngine.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/Null-logic-0/risk_engine"

  def project do
    [
      app: :risk_engine,
      version: @version,
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      source_url: @source_url
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger],
      mod: {RiskEngine.Application, []}
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:phoenix_pubsub, "~> 2.1"},

      # Dev/Test only
      {:ex_doc, "~> 0.31", only: :dev, runtime: false}
    ]
  end

  defp description do
    "A real-time portfolio risk engine built on OTP: ingests trades, tracks " <>
      "per-portfolio cash exposure, volatility, and drawdown, and broadcasts " <>
      "risk snapshots and threshold alerts over Phoenix.PubSub."
  end

  defp package do
    [
      name: :risk_engine,
      maintainers: ["Luka Tchelidze"],
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url},
      files: ~w(
        lib
        mix.exs
        README.md
        LICENSE
        CHANGELOG.md
      )
    ]
  end

  defp docs do
    [
      main: "RiskEngine",
      source_url: @source_url,
      source_ref: "v#{@version}",
      extras: ["README.md", "CHANGELOG.md", "LICENSE"]
    ]
  end
end
