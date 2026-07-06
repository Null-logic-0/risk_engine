defmodule RiskEngine.PortfolioSupervisorTest do
  use ExUnit.Case, async: true

  alias RiskEngine.PortfolioSupervisor

  defp unique_id, do: "supervisor_#{System.unique_integer([:positive])}"

  test "starts a new portfolio process" do
    id = unique_id()

    assert {:ok, pid} = PortfolioSupervisor.ensure_started(id)
    assert Process.alive?(pid)
  end

  test "returns the existing pid when a portfolio is already started" do
    id = unique_id()

    assert {:ok, pid1} = PortfolioSupervisor.ensure_started(id)
    assert {:ok, pid2} = PortfolioSupervisor.ensure_started(id)
    assert pid1 == pid2
  end

  test "registers the portfolio process under its id in the Registry" do
    id = unique_id()
    {:ok, pid} = PortfolioSupervisor.ensure_started(id)

    assert [{^pid, nil}] = Registry.lookup(RiskEngine.PortfolioRegistry, id)
  end

  test "different portfolio ids get different processes" do
    id1 = unique_id()
    id2 = unique_id()

    {:ok, pid1} = PortfolioSupervisor.ensure_started(id1)
    {:ok, pid2} = PortfolioSupervisor.ensure_started(id2)

    assert pid1 != pid2
  end
end
