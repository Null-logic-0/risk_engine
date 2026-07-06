defmodule RiskEngine.SimulatorTest do
  use ExUnit.Case, async: true

  test "the simulator process is alive and registered" do
    assert pid = Process.whereis(RiskEngine.Simulator)
    assert Process.alive?(pid)
  end

  test "handles :tick by submitting a random trade for a configured account/symbol" do
    Phoenix.PubSub.subscribe(RiskEngine.PubSub, "trades")

    send(RiskEngine.Simulator, :tick)

    assert_receive {:trade,
                     %{portfolio_id: portfolio_id, symbol: symbol, side: side, qty: qty, price: price}}
                    when portfolio_id in ["acct_1", "acct_2", "acct_3"] and
                           symbol in ["AAPL", "TSLA", "GOOG", "MSFT"] and
                           side in [:buy, :sell],
                    1_000

    assert qty in 1..20
    assert price > 50.0 and price < 550.0
  end

  test "surviving repeated ticks does not crash the process" do
    pid = Process.whereis(RiskEngine.Simulator)

    send(RiskEngine.Simulator, :tick)
    send(RiskEngine.Simulator, :tick)
    send(RiskEngine.Simulator, :tick)

    # round-trip through the mailbox to ensure the messages were processed
    :sys.get_state(pid)

    assert Process.alive?(pid)
  end
end
