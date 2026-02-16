defmodule OrderProcessing.Pipeline.Coordinator do
  @moduledoc """
  Coordinates concurrent order processing through the pipeline.

  Uses Task.async_stream for concurrent processing with backpressure control.
  Each order is processed independently in its own task.
  """

  use GenServer
  require Logger

  alias OrderProcessing.Domain.Order
  alias OrderProcessing.Infrastructure.OrderRegistry
  alias OrderProcessing.Pipeline.Stages

  @max_concurrency Application.compile_env(:order_processing, :max_concurrency, 10)
  @poll_interval Application.compile_env(:order_processing, :poll_interval, 100)

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Processes a single order asynchronously.
  """
  def process_order(order_data) do
    GenServer.call(__MODULE__, {:process_order, order_data})
  end

  @doc """
  Processes multiple orders concurrently.
  """
  def process_orders(orders) do
    GenServer.call(__MODULE__, {:process_orders, orders}, 60_000)
  end

  @doc """
  Awaits order completion.
  """
  def await_order(order_id, timeout) do
    GenServer.call(__MODULE__, {:await_order, order_id, timeout}, timeout + 1_000)
  end

  @impl true
  def init(_opts) do
    Logger.info("Pipeline coordinator started")
    {:ok, %{}}
  end

  @impl true
  def handle_call({:process_order, order_data}, _from, state) do
    order = Order.new(order_data)
    OrderRegistry.put_order(order)

    Task.Supervisor.start_child(OrderProcessing.OrderWorkerSupervisor, fn ->
      process_order_pipeline(order)
    end)

    {:reply, {:ok, order}, state}
  end

  @impl true
  def handle_call({:process_orders, orders}, _from, state) do
    results =
      orders
      |> Task.async_stream(
        fn order_data ->
          order = Order.new(order_data)
          OrderRegistry.put_order(order)
          process_order_pipeline(order)
        end,
        max_concurrency: @max_concurrency,
        timeout: 30_000
      )
      |> Enum.map(fn
        {:ok, result} -> result
        {:exit, reason} -> {:error, reason}
      end)

    {:reply, results, state}
  end

  @impl true
  def handle_call({:await_order, order_id, timeout}, _from, state) do
    result = poll_until_complete(order_id, timeout)
    {:reply, result, state}
  end

  @impl true
  def handle_info({ref, _result}, state) when is_reference(ref) do
    Process.demonitor(ref, [:flush])
    {:noreply, state}
  end

  @impl true
  def handle_info({:DOWN, _ref, :process, _pid, _reason}, state) do
    {:noreply, state}
  end

  defp process_order_pipeline(order) do
    Logger.info("Processing order #{order.id} in pipeline")

    result =
      with {:ok, validated_order} <- Stages.Validator.validate(order),
           {:ok, inventory_checked_order} <- Stages.InventoryChecker.check(validated_order),
           {:ok, payment_processed_order} <-
             Stages.PaymentProcessor.process(inventory_checked_order),
           {:ok, fulfilled_order} <- Stages.Fulfillment.prepare(payment_processed_order),
           {:ok, notified_order} <- Stages.Notifier.send_confirmation(fulfilled_order) do
        completed_order = Order.update_status(notified_order, :completed)
        Logger.info("Order #{order.id} completed successfully")
        {:ok, completed_order}
      else
        {:error, reason} ->
          failed_order = Order.mark_failed(order, reason)
          Logger.error("Order #{order.id} failed: #{reason}")
          {:error, failed_order}
      end

    case result do
      {:ok, final_order} -> OrderRegistry.put_order(final_order)
      {:error, failed_order} -> OrderRegistry.put_order(failed_order)
    end

    result
  end

  defp poll_until_complete(order_id, timeout) do
    deadline = System.monotonic_time(:millisecond) + timeout

    poll_loop(order_id, deadline)
  end

  defp poll_loop(order_id, deadline) do
    case OrderRegistry.get_order(order_id) do
      {:ok, %Order{status: :completed} = order} ->
        {:ok, order}

      {:ok, %Order{status: :failed} = order} ->
        {:error, order}

      {:ok, _order} ->
        if System.monotonic_time(:millisecond) < deadline do
          Process.sleep(@poll_interval)
          poll_loop(order_id, deadline)
        else
          {:error, :timeout}
        end

      {:error, :not_found} ->
        {:error, :not_found}
    end
  end
end
