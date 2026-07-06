defmodule RiskEngine.Portfolio do
  @moduledoc """
  Client API for interacting with a portfolio process.

  Each portfolio is a `GenServer` (see `RiskEngine.Portfolio.Server`)
  started under `RiskEngine.PortfolioSupervisor` and registered in
  `RiskEngine.PortfolioRegistry` under its `portfolio_id`. This module never
  holds a pid directly — every call is routed through the registry via
  `via/1`, so callers only ever need to know a portfolio's id.
  """

  alias RiskEngine.Portfolio.Server

  @typedoc "Identifies a portfolio, and the process that owns its state."
  @type portfolio_id :: String.t()

  @doc """
  Starts a portfolio process for `portfolio_id`, registering it in
  `RiskEngine.PortfolioRegistry`.

  Not usually called directly — use
  `RiskEngine.PortfolioSupervisor.ensure_started/1` instead, which starts
  the process under supervision and is safe to call even if one is already
  running.
  """
  @spec start_link(portfolio_id()) :: GenServer.on_start()
  def start_link(portfolio_id) do
    GenServer.start_link(Server, portfolio_id, name: via(portfolio_id))
  end

  @doc """
  Builds a child specification for starting a portfolio under a supervisor.

  Uses a `:transient` restart strategy: the process is restarted if it
  crashes, but not if it exits normally.
  """
  @spec child_spec(portfolio_id()) :: Supervisor.child_spec()
  def child_spec(portfolio_id) do
    %{
      id: {__MODULE__, portfolio_id},
      start: {__MODULE__, :start_link, [portfolio_id]},
      restart: :transient
    }
  end

  @doc """
  Asynchronously submits a trade to the portfolio identified by
  `portfolio_id`.

  Returns `:ok` immediately; the portfolio's exposure, volatility, and
  drawdown are recomputed and broadcast once the cast is processed.
  """
  @spec submit_trade(portfolio_id(), RiskEngine.TradeIngestion.trade()) :: :ok
  def submit_trade(portfolio_id, trade) do
    GenServer.cast(via(portfolio_id), {:submit_trade, trade})
  end

  @doc """
  Fetches the current state of the portfolio identified by `portfolio_id`.
  """
  @spec get_state(portfolio_id()) :: Server.t()
  def get_state(portfolio_id) do
    GenServer.call(via(portfolio_id), :get_state)
  end

  defp via(portfolio_id) do
    {:via, Registry, {RiskEngine.PortfolioRegistry, portfolio_id}}
  end
end
