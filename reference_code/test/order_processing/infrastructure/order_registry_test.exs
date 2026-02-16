defmodule OrderProcessing.Infrastructure.OrderRegistryTest do
  use ExUnit.Case
  alias OrderProcessing.Domain.Order
  alias OrderProcessing.Infrastructure.OrderRegistry

  setup do
    order = %Order{
      id: "TEST-ORDER-#{:rand.uniform(999999)}",
      customer_id: "CUST-TEST",
      items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
      total: 29.99,
      status: :pending,
      inserted_at: DateTime.utc_now(),
      updated_at: DateTime.utc_now()
    }

    {:ok, order: order}
  end

  describe "put_order/1 and get_order/1" do
    test "stores and retrieves an order", %{order: order} do
      assert :ok = OrderRegistry.put_order(order)
      assert {:ok, retrieved_order} = OrderRegistry.get_order(order.id)
      assert retrieved_order.id == order.id
      assert retrieved_order.customer_id == order.customer_id
    end

    test "returns error for non-existent order" do
      assert {:error, :not_found} = OrderRegistry.get_order("NON-EXISTENT-ID")
    end

    test "updates existing order", %{order: order} do
      OrderRegistry.put_order(order)

      updated_order = Order.update_status(order, :completed)
      OrderRegistry.put_order(updated_order)

      {:ok, retrieved} = OrderRegistry.get_order(order.id)
      assert retrieved.status == :completed
    end
  end

  describe "list_orders/1" do
    test "lists all orders", %{order: order} do
      OrderRegistry.put_order(order)
      orders = OrderRegistry.list_orders()

      assert Enum.any?(orders, fn o -> o.id == order.id end)
    end

    test "filters by status", %{order: order} do
      completed_order = Order.update_status(order, :completed)
      OrderRegistry.put_order(completed_order)

      completed_orders = OrderRegistry.list_orders(status: :completed)
      assert Enum.any?(completed_orders, fn o -> o.id == order.id end)
      assert Enum.all?(completed_orders, fn o -> o.status == :completed end)
    end

    test "filters by minimum total", %{order: order} do
      OrderRegistry.put_order(order)

      high_value_orders = OrderRegistry.list_orders(min_total: 100.00)
      refute Enum.any?(high_value_orders, fn o -> o.id == order.id end)

      all_orders = OrderRegistry.list_orders(min_total: 10.00)
      assert Enum.any?(all_orders, fn o -> o.id == order.id end)
    end

    test "filters by customer_id", %{order: order} do
      OrderRegistry.put_order(order)

      customer_orders = OrderRegistry.list_orders(customer_id: "CUST-TEST")
      assert Enum.any?(customer_orders, fn o -> o.id == order.id end)

      other_orders = OrderRegistry.list_orders(customer_id: "OTHER-CUSTOMER")
      refute Enum.any?(other_orders, fn o -> o.id == order.id end)
    end
  end

  describe "delete_order/1" do
    test "deletes an order", %{order: order} do
      OrderRegistry.put_order(order)
      assert {:ok, _} = OrderRegistry.get_order(order.id)

      assert :ok = OrderRegistry.delete_order(order.id)
      assert {:error, :not_found} = OrderRegistry.get_order(order.id)
    end
  end
end
