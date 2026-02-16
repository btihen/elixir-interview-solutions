defmodule OrderProcessingTest do
  use ExUnit.Case
  doctest OrderProcessing

  alias OrderProcessing.Domain.Order

  setup_all do
    {:ok, _} = Application.ensure_all_started(:order_processing)
    :ok
  end

  setup do
    :ok
  end

  describe "process_order/1" do
    test "successfully processes a valid order" do
      order_data = %{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [
          %{product_id: "PROD-1", quantity: 2, price: 29.99}
        ],
        total: 59.98
      }

      assert {:ok, order} = OrderProcessing.process_order(order_data)
      assert order.id == "ORDER-001"
      assert order.status == :pending

      assert {:ok, completed_order} = OrderProcessing.await_order("ORDER-001", 5_000)
      assert completed_order.status == :completed
      assert completed_order.metadata[:transaction_id]
      assert completed_order.metadata[:tracking_number]
      assert completed_order.metadata[:notification_sent]
    end

    test "processes high-value order with priority warehouse" do
      order_data = %{
        id: "ORDER-002",
        customer_id: "CUST-456",
        items: [
          %{product_id: "PROD-EXPENSIVE", quantity: 1, price: 999.99}
        ],
        total: 999.99
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:ok, completed_order} = OrderProcessing.await_order("ORDER-002", 5_000)
      assert completed_order.status == :completed
      assert completed_order.metadata[:warehouse] == "WAREHOUSE-PRIORITY"
    end

    test "fails when product is out of stock" do
      order_data = %{
        id: "ORDER-003",
        customer_id: "CUST-789",
        items: [
          %{product_id: "PROD-OUT-OF-STOCK", quantity: 1, price: 49.99}
        ],
        total: 49.99
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:error, failed_order} = OrderProcessing.await_order("ORDER-003", 5_000)
      assert failed_order.status == :failed
      assert failed_order.error =~ "not available"
    end

    test "fails when payment is declined" do
      order_data = %{
        id: "ORDER-004",
        customer_id: "CUST-DECLINED",
        items: [
          %{product_id: "PROD-1", quantity: 1, price: 29.99}
        ],
        total: 29.99
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:error, failed_order} = OrderProcessing.await_order("ORDER-004", 5_000)
      assert failed_order.status == :failed
      assert failed_order.error =~ "declined"
    end

    test "fails validation with missing fields" do
      order_data = %{
        id: "ORDER-005",
        items: []
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:error, failed_order} = OrderProcessing.await_order("ORDER-005", 5_000)
      assert failed_order.status == :failed
      assert failed_order.error =~ "Missing"
    end

    test "fails validation with empty items" do
      order_data = %{
        id: "ORDER-006",
        customer_id: "CUST-123",
        items: [],
        total: 0
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:error, failed_order} = OrderProcessing.await_order("ORDER-006", 5_000)
      assert failed_order.status == :failed
      assert failed_order.error =~ "at least one item"
    end

    test "fails when amount exceeds transaction limit" do
      order_data = %{
        id: "ORDER-007",
        customer_id: "CUST-123",
        items: [
          %{product_id: "PROD-1", quantity: 1, price: 15_000.00}
        ],
        total: 15_000.00
      }

      assert {:ok, _order} = OrderProcessing.process_order(order_data)
      assert {:error, failed_order} = OrderProcessing.await_order("ORDER-007", 5_000)
      assert failed_order.status == :failed
      assert failed_order.error =~ "exceeds transaction limit"
    end
  end

  describe "process_orders/1 - concurrent processing" do
    test "processes multiple orders concurrently" do
      orders = [
        %{
          id: "CONCURRENT-001",
          customer_id: "CUST-1",
          items: [%{product_id: "PROD-1", quantity: 1, price: 50.00}],
          total: 50.00
        },
        %{
          id: "CONCURRENT-002",
          customer_id: "CUST-2",
          items: [%{product_id: "PROD-2", quantity: 1, price: 75.00}],
          total: 75.00
        },
        %{
          id: "CONCURRENT-003",
          customer_id: "CUST-3",
          items: [%{product_id: "PROD-3", quantity: 1, price: 100.00}],
          total: 100.00
        }
      ]

      results = OrderProcessing.process_orders(orders)

      assert length(results) == 3
      assert Enum.all?(results, fn
        {:ok, %Order{status: :completed}} -> true
        _ -> false
      end)
    end

    test "handles mixed success and failure in concurrent processing" do
      orders = [
        %{
          id: "MIXED-001",
          customer_id: "CUST-1",
          items: [%{product_id: "PROD-1", quantity: 1, price: 50.00}],
          total: 50.00
        },
        %{
          id: "MIXED-002",
          customer_id: "CUST-DECLINED",
          items: [%{product_id: "PROD-2", quantity: 1, price: 75.00}],
          total: 75.00
        }
      ]

      results = OrderProcessing.process_orders(orders)

      assert length(results) == 2
      assert Enum.count(results, fn
        {:ok, %Order{status: :completed}} -> true
        _ -> false
      end) == 1
      assert Enum.count(results, fn
        {:error, %Order{status: :failed}} -> true
        _ -> false
      end) == 1
    end
  end

  describe "get_order_status/1" do
    test "retrieves status of processed order" do
      order_data = %{
        id: "STATUS-001",
        customer_id: "CUST-123",
        items: [%{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 29.99
      }

      {:ok, _} = OrderProcessing.process_order(order_data)
      {:ok, _} = OrderProcessing.await_order("STATUS-001", 5_000)

      assert {:ok, order} = OrderProcessing.get_order_status("STATUS-001")
      assert order.status == :completed
    end

    test "returns error for non-existent order" do
      assert {:error, :not_found} = OrderProcessing.get_order_status("NON-EXISTENT")
    end
  end

  describe "list_orders/1" do
    setup do
      OrderProcessing.process_order(%{
        id: "LIST-001",
        customer_id: "CUST-1",
        items: [%{product_id: "PROD-1", quantity: 1, price: 50.00}],
        total: 50.00
      })

      OrderProcessing.process_order(%{
        id: "LIST-002",
        customer_id: "CUST-2",
        items: [%{product_id: "PROD-2", quantity: 1, price: 150.00}],
        total: 150.00
      })

      OrderProcessing.process_order(%{
        id: "LIST-003",
        customer_id: "CUST-DECLINED",
        items: [%{product_id: "PROD-3", quantity: 1, price: 75.00}],
        total: 75.00
      })

      Process.sleep(1_000)
      :ok
    end

    test "lists all orders" do
      orders = OrderProcessing.list_orders()
      assert length(orders) >= 3
    end

    test "filters orders by status" do
      completed_orders = OrderProcessing.list_orders(status: :completed)
      assert Enum.all?(completed_orders, &(&1.status == :completed))

      failed_orders = OrderProcessing.list_orders(status: :failed)
      assert Enum.all?(failed_orders, &(&1.status == :failed))
    end

    test "filters orders by minimum total" do
      high_value_orders = OrderProcessing.list_orders(min_total: 100.00)
      assert Enum.all?(high_value_orders, &(&1.total >= 100.00))
    end

    test "filters orders by customer_id" do
      customer_orders = OrderProcessing.list_orders(customer_id: "CUST-1")
      assert Enum.all?(customer_orders, &(&1.customer_id == "CUST-1"))
    end
  end
end
