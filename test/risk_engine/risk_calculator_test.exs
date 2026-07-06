defmodule RiskEngine.RiskCalculatorTest do
  use ExUnit.Case, async: true

  alias RiskEngine.RiskCalculator

  describe "volatility/1" do
    test "returns 0.0 for no trades" do
      assert RiskCalculator.volatility([]) == 0.0
    end

    test "returns 0.0 for a single trade" do
      trades = [%{qty: 10, price: 100.0, side: :buy}]
      assert RiskCalculator.volatility(trades) == 0.0
    end

    test "computes the standard deviation of signed notionals" do
      trades = [
        %{qty: 10, price: 100.0, side: :buy},
        %{qty: 10, price: 100.0, side: :sell}
      ]

      assert_in_delta RiskCalculator.volatility(trades), 1000.0, 0.0001
    end

    test "returns 0.0 when all recent trades have the same signed notional" do
      trades = for _ <- 1..3, do: %{qty: 10, price: 100.0, side: :buy}
      assert RiskCalculator.volatility(trades) == 0.0
    end

    test "only considers the most recent `window` trades (default 10)" do
      recent_trades = for _ <- 1..10, do: %{qty: 10, price: 100.0, side: :buy}
      old_outlier = %{qty: 1_000_000, price: 1.0, side: :sell}

      # trades are stored newest-first, so the outlier being last means it's outside the window
      trades = recent_trades ++ [old_outlier]

      assert RiskCalculator.volatility(trades) == 0.0
    end
  end

  describe "drawdown/2" do
    test "returns 0.0 when peak is zero" do
      assert RiskCalculator.drawdown(500.0, 0.0) == 0.0
    end

    test "returns 0.0 when magnitude equals peak" do
      assert RiskCalculator.drawdown(1000.0, 1000.0) == 0.0
    end

    test "returns the percentage drop from peak" do
      assert_in_delta RiskCalculator.drawdown(750.0, 1000.0), 25.0, 0.0001
    end

    test "returns a negative value when magnitude exceeds peak" do
      assert_in_delta RiskCalculator.drawdown(1200.0, 1000.0), -20.0, 0.0001
    end
  end
end
