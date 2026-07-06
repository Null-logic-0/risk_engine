defmodule RiskEngine.PortfolioSupervisor do
  @moduledoc """
  `DynamicSupervisor` that starts and supervises `RiskEngine.Portfolio`
  processes on demand — one per portfolio id.

  Portfolios aren't started up front, since the set of portfolio ids isn't
  known ahead of time. Instead, `ensure_started/1` is called whenever a
  trade arrives for a portfolio id (see `RiskEngine.TradeIngestion.submit/1`),
  lazily starting the process the first time it's needed.
  """

  use DynamicSupervisor

  @doc false
  def start_link(_opts) do
    DynamicSupervisor.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  @impl true
  def init(:ok) do
    DynamicSupervisor.init(strategy: :one_for_one)
  end

  @doc """
  Starts a `RiskEngine.Portfolio` for `portfolio_id` if one isn't already
  running.

  Returns `{:ok, pid}` whether the process was newly started or already
  existed, so callers don't need to handle the "already started" case
  themselves.
  """
  @spec ensure_started(RiskEngine.Portfolio.portfolio_id()) :: {:ok, pid()} | {:error, term()}
  def ensure_started(portfolio_id) do
    case DynamicSupervisor.start_child(__MODULE__, {RiskEngine.Portfolio, portfolio_id}) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, pid}} -> {:ok, pid}
      other -> other
    end
  end
end
