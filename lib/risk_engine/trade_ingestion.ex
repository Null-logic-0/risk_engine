defmodule RiskEngine.TradeIngestion do
  @moduledoc """
  Single entry point for feeding trades into the risk engine.

  `submit/1` is the boundary between the outside world (a market data feed,
  an API endpoint, `RiskEngine.Simulator`, ...) and the rest of the system.
  It validates the trade, makes sure a `RiskEngine.Portfolio` process exists
  for the portfolio, forwards the trade to it, and broadcasts the raw trade
  on the `"trades"` PubSub topic for any interested observers.
  """

  @typedoc """
  A single buy or sell order for a portfolio.

    * `:portfolio_id` — identifies which `RiskEngine.Portfolio` the trade
      belongs to. A new portfolio process is started automatically the
      first time an id is seen.
    * `:symbol` — the ticker traded, e.g. `"AAPL"`.
    * `:side` — `:buy` or `:sell`.
    * `:qty` — number of units traded. Must be a positive number.
    * `:price` — price per unit. Must be a positive number.
  """
  @type trade :: %{
          portfolio_id: String.t(),
          symbol: String.t(),
          side: :buy | :sell,
          qty: number(),
          price: number()
        }

  @topic "trades"

  @doc """
  Submits a trade for a portfolio.

  Ensures the portfolio process exists, forwards the trade to it, and
  broadcasts it on the `"trades"` topic for observers.

  Returns `:ok` on success, or `{:error, :invalid_trade}` if `trade` is
  missing required fields or has a value outside its valid range (e.g. a
  non-positive `:qty` or `:price`, or a `:side` other than `:buy`/`:sell`).
  """
  @spec submit(trade()) :: :ok | {:error, :invalid_trade}
  def submit(trade) do
    with :ok <- validate(trade) do
      {:ok, _pid} = RiskEngine.PortfolioSupervisor.ensure_started(trade.portfolio_id)

      RiskEngine.Portfolio.submit_trade(trade.portfolio_id, trade)
      Phoenix.PubSub.broadcast(RiskEngine.PubSub, @topic, {:trade, trade})
      :ok
    end
  end

  defp validate(%{portfolio_id: id, symbol: sym, side: side, qty: qty, price: price})
       when is_binary(id) and is_binary(sym) and side in [:buy, :sell] and
              is_number(qty) and qty > 0 and is_number(price) and price > 0,
       do: :ok

  defp validate(_trade), do: {:error, :invalid_trade}
end
