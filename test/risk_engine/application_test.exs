defmodule RiskEngine.ApplicationTest do
  use ExUnit.Case, async: true

  test "the core supervision tree is up" do
    assert Process.whereis(RiskEngine.Supervisor)
    assert Process.whereis(RiskEngine.PubSub)
    assert Process.whereis(RiskEngine.PortfolioRegistry)
    assert Process.whereis(RiskEngine.PortfolioSupervisor)
    assert Process.whereis(RiskEngine.Simulator)
  end

  test "the portfolio supervisor is a running DynamicSupervisor" do
    assert %{active: active} = DynamicSupervisor.count_children(RiskEngine.PortfolioSupervisor)
    assert is_integer(active)
  end
end
