defmodule RiskEngine.PortfolioTest do
  use ExUnit.Case, async: true

  alias RiskEngine.{Portfolio, PortfolioSupervisor}

  defp unique_id, do: "portfolio_#{System.unique_integer([:positive])}"

  defp trade(overrides) do
    %{symbol: "AAPL", side: :buy, qty: 10, price: 100.0}
    |> Map.merge(overrides)
  end

  defp start_portfolio! do
    id = unique_id()
    {:ok, _pid} = PortfolioSupervisor.ensure_started(id)
    id
  end

  test "a freshly started portfolio has zeroed-out state" do
    id = start_portfolio!()
    state = Portfolio.get_state(id)

    assert state.id == id
    assert state.trades == []
    assert state.cash_exposure == 0.0
    assert state.peak_exposure == 0.0
    assert state.volatility == 0.0
    assert state.drawdown_pct == 0.0
    assert state.updated_at == nil
  end

  test "tracks cash exposure and trade history across submissions" do
    id = start_portfolio!()

    Portfolio.submit_trade(id, trade(%{side: :buy, qty: 10, price: 100.0}))
    Portfolio.submit_trade(id, trade(%{side: :sell, qty: 5, price: 100.0}))

    state = Portfolio.get_state(id)
    assert state.cash_exposure == 500.0
    assert state.peak_exposure == 1000.0
    assert length(state.trades) == 2
    assert %DateTime{} = state.updated_at
  end

  test "peak_exposure only ever grows" do
    id = start_portfolio!()

    Portfolio.submit_trade(id, trade(%{side: :buy, qty: 10, price: 100.0}))
    Portfolio.submit_trade(id, trade(%{side: :sell, qty: 2, price: 100.0}))
    Portfolio.submit_trade(id, trade(%{side: :buy, qty: 1, price: 50.0}))

    state = Portfolio.get_state(id)
    assert state.peak_exposure == 1000.0
  end

  test "drawdown_pct reflects the pullback from peak exposure" do
    id = start_portfolio!()

    Portfolio.submit_trade(id, trade(%{side: :buy, qty: 10, price: 100.0}))
    Portfolio.submit_trade(id, trade(%{side: :sell, qty: 5, price: 100.0}))

    state = Portfolio.get_state(id)
    assert_in_delta state.drawdown_pct, 50.0, 0.0001
  end

  test "child_spec/1 uses a transient restart strategy keyed by portfolio_id" do
    spec = Portfolio.child_spec("some_id")
    assert spec.id == {Portfolio, "some_id"}
    assert spec.restart == :transient
    assert spec.start == {Portfolio, :start_link, ["some_id"]}
  end
end
