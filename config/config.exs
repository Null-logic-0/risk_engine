import Config

config :risk_engine, RiskEngine.RiskCalculator, window: 10

config :risk_engine, RiskEngine.RiskBroadcaster,
  risk_topic: "portfolio:risk",
  alerts_topic: "alerts",
  drawdown_threshold: 20.0,
  volatility_threshold: 5_000.0

config :risk_engine, RiskEngine.Simulator,
  tick_interval: 1_000,
  portfolio_ids: ["acct_1", "acct_2", "acct_3"],
  symbols: ["AAPL", "TSLA", "GOOG", "MSFT"]
