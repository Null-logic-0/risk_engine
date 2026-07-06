defmodule RiskEngine.Portfolio.Server do
  @moduledoc """
  `GenServer` callbacks for portfolio state management.

  Not called directly — use `RiskEngine.Portfolio`'s client API instead.
  Each server owns the state for a single portfolio: its trade history,
  running cash exposure, and the derived risk metrics (volatility and
  drawdown) recomputed by `RiskEngine.RiskCalculator` after every trade.
  Updates are published via `RiskEngine.RiskBroadcaster`.
  """

  use GenServer

  alias RiskEngine.{RiskCalculator, RiskBroadcaster}

  @typedoc """
  A portfolio's state.

    * `:id` — the portfolio id.
    * `:trades` — trades applied so far, most recent first.
    * `:cash_exposure` — signed net exposure (buys add, sells subtract).
    * `:peak_exposure` — the highest absolute exposure ever observed; only
      ever grows, and is the reference point for `:drawdown_pct`.
    * `:volatility` — standard deviation of recent signed trade notionals,
      see `RiskEngine.RiskCalculator.volatility/1`.
    * `:drawdown_pct` — percentage pullback from `:peak_exposure`, see
      `RiskEngine.RiskCalculator.drawdown/2`.
    * `:updated_at` — timestamp of the last processed trade, or `nil` if no
      trade has been submitted yet.
  """
  @type t :: %{
          id: String.t(),
          trades: [RiskEngine.TradeIngestion.trade()],
          cash_exposure: float(),
          peak_exposure: float(),
          volatility: float(),
          drawdown_pct: float(),
          updated_at: DateTime.t() | nil
        }

  @impl true
  def init(portfolio_id) do
    state = %{
      id: portfolio_id,
      trades: [],
      cash_exposure: 0.0,
      peak_exposure: 0.0,
      volatility: 0.0,
      drawdown_pct: 0.0,
      updated_at: nil
    }

    {:ok, state}
  end

  @impl true
  def handle_cast({:submit_trade, trade}, state) do
    notional = trade.qty * trade.price
    signed = if trade.side == :buy, do: notional, else: -notional

    new_exposure = state.cash_exposure + signed
    new_trades = [trade | state.trades]
    exposure_magnitude = abs(new_exposure)
    new_peak = max(state.peak_exposure, exposure_magnitude)

    new_state = %{
      state
      | trades: new_trades,
        cash_exposure: new_exposure,
        peak_exposure: new_peak,
        volatility: RiskCalculator.volatility(new_trades),
        drawdown_pct: RiskCalculator.drawdown(exposure_magnitude, new_peak),
        updated_at: DateTime.utc_now()
    }

    RiskBroadcaster.broadcast_risk_update(new_state)
    RiskBroadcaster.check_alerts(new_state)

    {:noreply, new_state}
  end

  @impl true
  def handle_call(:get_state, _from, state), do: {:reply, state, state}
end
