defmodule RiskEngine.RiskBroadcasterTest do
  use ExUnit.Case, async: true

  alias RiskEngine.RiskBroadcaster

  defp state(overrides) do
    %{
      id: "broadcaster_#{System.unique_integer([:positive])}",
      cash_exposure: 100.0,
      peak_exposure: 100.0,
      volatility: 0.0,
      drawdown_pct: 0.0,
      updated_at: DateTime.utc_now()
    }
    |> Map.merge(overrides)
  end

  test "broadcast_risk_update publishes a snapshot on the risk topic" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "portfolio:risk")
    s = state(%{cash_exposure: 250.0, peak_exposure: 400.0, volatility: 12.5, drawdown_pct: 37.5})

    RiskBroadcaster.broadcast_risk_update(s)

    assert_receive {:risk_update, snapshot}
    assert snapshot.portfolio_id == s.id
    assert snapshot.cash_exposure == 250.0
    assert snapshot.peak_exposure == 400.0
    assert snapshot.volatility == 12.5
    assert snapshot.drawdown_pct == 37.5
    assert snapshot.updated_at == s.updated_at
  end

  test "check_alerts broadcasts a drawdown alert above the threshold" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "alerts")
    s = state(%{drawdown_pct: 25.0})

    RiskBroadcaster.check_alerts(s)

    assert_receive {:alert, %{type: :drawdown, value: 25.0, portfolio_id: portfolio_id}}
    assert portfolio_id == s.id
  end

  test "check_alerts broadcasts a volatility alert above the threshold" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "alerts")
    s = state(%{volatility: 6_000.0})

    RiskBroadcaster.check_alerts(s)

    assert_receive {:alert, %{type: :volatility, value: 6_000.0, portfolio_id: portfolio_id}}
    assert portfolio_id == s.id
  end

  test "check_alerts can broadcast both a drawdown and a volatility alert" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "alerts")
    s = state(%{drawdown_pct: 30.0, volatility: 7_000.0})

    RiskBroadcaster.check_alerts(s)

    assert_receive {:alert, %{type: :drawdown}}
    assert_receive {:alert, %{type: :volatility}}
  end

  test "check_alerts does not broadcast when both metrics are within thresholds" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "alerts")
    s = state(%{drawdown_pct: 5.0, volatility: 100.0})

    RiskBroadcaster.check_alerts(s)

    refute_receive {:alert, _}, 100
  end
end
