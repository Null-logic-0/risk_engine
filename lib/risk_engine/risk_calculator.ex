defmodule RiskEngine.RiskCalculator do
  @moduledoc """
  Pure risk math — no process, no state, no side effects.

  Given a portfolio's trade history and running exposure figures, computes
  the two risk metrics tracked per portfolio: `volatility/1` and
  `drawdown/2`. Both are called from `RiskEngine.Portfolio.Server` after
  every trade.
  """

  defp window do
    Application.get_env(:risk_engine, __MODULE__, [])
    |> Keyword.get(:window, 10)
  end

  @doc """
  Computes the volatility of a portfolio's most recent trades, as the
  standard deviation of their signed notional values (`qty * price`,
  negated for sells).

  Only the most recent trades are considered, up to a configured window
  size (default `10`):

      config :risk_engine, RiskEngine.RiskCalculator, window: 10

  `trades` is expected to be ordered most-recent-first, which is how
  `RiskEngine.Portfolio.Server` maintains its trade history.

  Returns `0.0` for an empty list or a single trade, since standard
  deviation is undefined (or trivially zero) below two data points.
  """
  @spec volatility([RiskEngine.TradeIngestion.trade()]) :: float()
  def volatility(trades) do
    recent = Enum.take(trades, window())

    signed_notionals =
      Enum.map(recent, fn t ->
        notional = t.qty * t.price
        if t.side == :buy, do: notional, else: -notional
      end)

    case signed_notionals do
      [] -> 0.0
      [_single] -> 0.0
      values -> std_dev(values)
    end
  end

  @doc """
  Computes the percentage pullback of `magnitude` from `peak`.

  `peak` is expected to be the highest exposure magnitude a portfolio has
  ever reached, and `magnitude` its current exposure magnitude — so a
  return value of `20.0` means the portfolio has given back 20% of its peak
  exposure. Returns `0.0` when `peak` is `0.0`, to avoid dividing by zero
  before a portfolio has any exposure.
  """
  @spec drawdown(magnitude :: number(), peak :: number()) :: float()
  def drawdown(_magnitude, peak) when peak == 0.0, do: 0.0

  def drawdown(magnitude, peak) do
    (peak - magnitude) / peak * 100
  end

  defp std_dev(values) do
    n = length(values)
    mean = Enum.sum(values) / n

    variance =
      values
      |> Enum.map(fn v -> :math.pow(v - mean, 2) end)
      |> Enum.sum()
      |> Kernel./(n)

    :math.sqrt(variance)
  end
end
