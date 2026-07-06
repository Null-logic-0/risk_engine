defmodule RiskEngine.Simulator do
  @moduledoc """
  Generates a steady stream of random trades so the risk engine has data to
  process without a real market feed.

  On a timer (default every second), submits a random trade for a random
  portfolio id and symbol drawn from the configured pools, through
  `RiskEngine.TradeIngestion.submit/1` — exactly as an external feed would.

      config :risk_engine, RiskEngine.Simulator,
        tick_interval: 1_000,
        portfolio_ids: ["acct_1", "acct_2", "acct_3"],
        symbols: ["AAPL", "TSLA", "GOOG", "MSFT"]

  Intended for local development and demos, not production trade data.
  """

  use GenServer

  defp config do
    Application.get_env(:risk_engine, __MODULE__, [])
  end

  defp tick_interval, do: Keyword.get(config(), :tick_interval, 1_000)
  defp portfolio_ids, do: Keyword.get(config(), :portfolio_ids, ["acct_1", "acct_2", "acct_3"])
  defp symbols, do: Keyword.get(config(), :symbols, ["AAPL", "TSLA", "GOOG", "MSFT"])

  @doc false
  def start_link(_opts) do
    GenServer.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  @impl true
  def init(:ok) do
    :timer.send_interval(tick_interval(), :tick)
    {:ok, %{}}
  end

  @impl true
  def handle_info(:tick, state) do
    trade = random_trade()
    RiskEngine.TradeIngestion.submit(trade)
    {:noreply, state}
  end

  defp random_trade() do
    %{
      portfolio_id: Enum.random(portfolio_ids()),
      symbol: Enum.random(symbols()),
      side: Enum.random([:buy, :sell]),
      qty: Enum.random(1..20),
      price: :rand.uniform() * 500 + 50
    }
  end
end
