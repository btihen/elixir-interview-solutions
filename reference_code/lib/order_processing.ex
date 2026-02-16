defmodule OrderProcessing do
  @moduledoc """
  Public API for the Order Processing System.

  This module provides the main entry point for processing orders through
  a concurrent, fault-tolerant pipeline.

  ## Architecture

  The system uses:
  - **Concurrent Processing**: Multiple orders processed simultaneously via Task.async_stream
  - **ETS Storage**: Fast, concurrent access to order state
  - **Message Passing**: Decoupled stages communicate via function composition
  - **Supervision**: Fault tolerance through OTP supervision trees

  ## Example

      iex> {:ok, order} = OrderProcessing.process_order(%{
      ...>   id: "ORDER-001",
      ...>   customer_id: "CUST-123",
      ...>   items: [%{product_id: "PROD-1", quantity: 2, price: 29.99}],
      ...>   total: 59.98
      ...> })
      iex> order.status
      :pending
      iex> {:ok, completed} = OrderProcessing.await_order("ORDER-001")
      iex> completed.status
      :completed
  """

  alias OrderProcessing.Infrastructure.OrderRegistry
  alias OrderProcessing.Pipeline.Coordinator

  @doc """
  Processes an order through the complete pipeline.

  The order is processed asynchronously through multiple stages.
  Returns immediately with `{:ok, order}` containing initial state,
  or `{:error, reason}` if validation fails.

  Use `get_order_status/1` to check processing progress.
  """
  @spec process_order(map()) :: {:ok, Order.t()} | {:error, term()}
  def process_order(order_data) when is_map(order_data) do
    Coordinator.process_order(order_data)
  end

  @doc """
  Processes multiple orders concurrently.

  Returns a list of results for each order.
  """
  @spec process_orders([map()]) :: [{:ok, Order.t()} | {:error, term()}]
  def process_orders(orders) when is_list(orders) do
    Coordinator.process_orders(orders)
  end

  @doc """
  Gets the current status of an order by ID.
  """
  @spec get_order_status(String.t()) :: {:ok, Order.t()} | {:error, :not_found}
  def get_order_status(order_id) when is_binary(order_id) do
    OrderRegistry.get_order(order_id)
  end

  @doc """
  Lists all orders with optional filtering.

  ## Options
    * `:status` - Filter by order status
    * `:min_total` - Filter orders with total >= this amount
    * `:customer_id` - Filter by customer ID
  """
  @spec list_orders(keyword()) :: [Order.t()]
  def list_orders(opts \\ []) do
    OrderRegistry.list_orders(opts)
  end

  @doc """
  Awaits completion of an order.

  Polls the order status until it reaches a terminal state (:completed or :failed).
  Returns the final order state or times out.
  """
  @spec await_order(String.t(), timeout()) :: {:ok, Order.t()} | {:error, term()}
  def await_order(order_id, timeout \\ 30_000) do
    Coordinator.await_order(order_id, timeout)
  end
end
