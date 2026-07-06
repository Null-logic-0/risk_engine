defmodule RiskEngine.TradeIngestionTest do
  use ExUnit.Case, async: true

  alias RiskEngine.{TradeIngestion, Portfolio}

  defp unique_id, do: "trade_ingestion_#{System.unique_integer([:positive])}"

  defp valid_trade(overrides \\ %{}) do
    %{portfolio_id: unique_id(), symbol: "AAPL", side: :buy, qty: 10, price: 100.0}
    |> Map.merge(overrides)
  end

  test "accepts a valid trade, starts its portfolio, and updates state" do
    trade = valid_trade()

    assert :ok = TradeIngestion.submit(trade)

    state = Portfolio.get_state(trade.portfolio_id)
    assert state.cash_exposure == 1000.0
    assert length(state.trades) == 1
  end

  test "broadcasts the trade on the trades topic" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "trades")
    trade = valid_trade()

    assert :ok = TradeIngestion.submit(trade)

    assert_receive {:trade, ^trade}
  end

  test "rejects a trade with an invalid side" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{side: :hold}))
  end

  test "rejects a trade with non-positive qty" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{qty: 0}))
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{qty: -5}))
  end

  test "rejects a trade with non-positive price" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{price: 0}))
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{price: -1.0}))
  end

  test "rejects a trade with non-numeric qty or price" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{qty: "10"}))
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{price: "100.0"}))
  end

  test "rejects a trade with a non-binary portfolio_id or symbol" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{portfolio_id: 123}))
    assert {:error, :invalid_trade} = TradeIngestion.submit(valid_trade(%{symbol: :AAPL}))
  end

  test "rejects a trade missing required fields" do
    assert {:error, :invalid_trade} = TradeIngestion.submit(%{portfolio_id: unique_id()})
  end

  test "does not broadcast an invalid trade" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "trades")
    id = unique_id()
    TradeIngestion.submit(valid_trade(%{portfolio_id: id, side: :hold}))
    refute_receive {:trade, %{portfolio_id: ^id}}, 100
  end
end
