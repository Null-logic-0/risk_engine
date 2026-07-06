defmodule RiskEngine.RiskBroadcaster do
  @moduledoc """
  Owns the PubSub topics, alert thresholds, and broadcasting logic for
  portfolio risk events.

  Two kinds of messages go out over `RiskEngine.PubSub`:

    * `{:risk_update, snapshot}` on the risk topic (default
      `"portfolio:risk"`) — sent after every trade, regardless of whether
      any threshold was crossed.
    * `{:alert, alert}` on the alerts topic (default `"alerts"`) — sent only
      when a portfolio's drawdown or volatility exceeds its configured
      threshold.

  Topics and thresholds are configurable per environment:

      config :risk_engine, RiskEngine.RiskBroadcaster,
        risk_topic: "portfolio:risk",
        alerts_topic: "alerts",
        drawdown_threshold: 20.0,
        volatility_threshold: 5_000.0
  """

  @typedoc "A point-in-time snapshot of a portfolio's risk metrics."
  @type snapshot :: %{
          portfolio_id: String.t(),
          cash_exposure: float(),
          peak_exposure: float(),
          volatility: float(),
          drawdown_pct: float(),
          updated_at: DateTime.t() | nil
        }

  @typedoc "A threshold breach for a single portfolio metric."
  @type alert :: %{
          portfolio_id: String.t(),
          type: :drawdown | :volatility,
          value: float(),
          at: DateTime.t()
        }

  defp config do
    Application.get_env(:risk_engine, __MODULE__, [])
  end

  defp risk_topic, do: Keyword.get(config(), :risk_topic, "portfolio:risk")
  defp alerts_topic, do: Keyword.get(config(), :alerts_topic, "alerts")
  defp drawdown_threshold, do: Keyword.get(config(), :drawdown_threshold, 20.0)
  defp volatility_threshold, do: Keyword.get(config(), :volatility_threshold, 5_000.0)

  @doc """
  Broadcasts the current risk snapshot for a portfolio on the risk topic.

  Sends `{:risk_update, snapshot}` unconditionally — call `check_alerts/1`
  separately to raise threshold alerts.
  """
  @spec broadcast_risk_update(RiskEngine.Portfolio.Server.t()) :: :ok | {:error, term()}
  def broadcast_risk_update(state) do
    snapshot = %{
      portfolio_id: state.id,
      cash_exposure: state.cash_exposure,
      peak_exposure: state.peak_exposure,
      volatility: state.volatility,
      drawdown_pct: state.drawdown_pct,
      updated_at: state.updated_at
    }

    Phoenix.PubSub.broadcast(RiskEngine.PubSub, risk_topic(), {:risk_update, snapshot})
  end

  @doc """
  Checks a portfolio's drawdown and volatility against their configured
  thresholds and broadcasts a `{:alert, alert}` message on the alerts topic
  for each one that's exceeded.

  A single call can raise zero, one, or both kinds of alert.
  """
  @spec check_alerts(RiskEngine.Portfolio.Server.t()) :: :ok | {:error, term()} | nil
  def check_alerts(state) do
    if state.drawdown_pct > drawdown_threshold() do
      broadcast_alert(state, :drawdown, state.drawdown_pct)
    end

    if state.volatility > volatility_threshold() do
      broadcast_alert(state, :volatility, state.volatility)
    end
  end

  defp broadcast_alert(state, type, value) do
    alert = %{
      portfolio_id: state.id,
      type: type,
      value: value,
      at: DateTime.utc_now()
    }

    Phoenix.PubSub.broadcast(RiskEngine.PubSub, alerts_topic(), {:alert, alert})
  end
end
