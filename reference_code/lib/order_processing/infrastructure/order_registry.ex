defmodule OrderProcessing.Infrastructure.OrderRegistry do
  @moduledoc """
  ETS-based order registry for fast, concurrent access to order state.

  This provides a scalable alternative to storing all state in a single GenServer.
  Multiple processes can read/write concurrently without bottlenecks.
  """

  use GenServer
  require Logger

  alias OrderProcessing.Domain.Order

  @table_name :order_registry

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Stores or updates an order in the registry.
  """
  @spec put_order(Order.t()) :: :ok
  def put_order(%Order{} = order) do
    :ets.insert(@table_name, {order.id, order})
    :ok
  end

  @doc """
  Retrieves an order by ID.
  """
  @spec get_order(String.t()) :: {:ok, Order.t()} | {:error, :not_found}
  def get_order(order_id) when is_binary(order_id) do
    case :ets.lookup(@table_name, order_id) do
      [{^order_id, order}] -> {:ok, order}
      [] -> {:error, :not_found}
    end
  end

  @doc """
  Lists all orders with optional filtering.
  """
  @spec list_orders(keyword()) :: [Order.t()]
  def list_orders(opts \\ []) do
    @table_name
    |> :ets.tab2list()
    |> Enum.map(fn {_id, order} -> order end)
    |> apply_filters(opts)
  end

  @doc """
  Deletes an order from the registry.
  """
  @spec delete_order(String.t()) :: :ok
  def delete_order(order_id) when is_binary(order_id) do
    :ets.delete(@table_name, order_id)
    :ok
  end

  @impl true
  def init(_opts) do
    :ets.new(@table_name, [:named_table, :public, :set, read_concurrency: true])
    Logger.info("Order registry started with ETS table: #{@table_name}")
    {:ok, %{}}
  end

  defp apply_filters(orders, []), do: orders

  defp apply_filters(orders, opts) do
    orders
    |> filter_by_status(opts[:status])
    |> filter_by_min_total(opts[:min_total])
    |> filter_by_customer(opts[:customer_id])
  end

  defp filter_by_status(orders, nil), do: orders
  defp filter_by_status(orders, status), do: Enum.filter(orders, &(&1.status == status))

  defp filter_by_min_total(orders, nil), do: orders
  defp filter_by_min_total(orders, min), do: Enum.filter(orders, &(&1.total >= min))

  defp filter_by_customer(orders, nil), do: orders

  defp filter_by_customer(orders, customer_id),
    do: Enum.filter(orders, &(&1.customer_id == customer_id))
end
