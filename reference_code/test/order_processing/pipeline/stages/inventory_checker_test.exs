defmodule OrderProcessing.Pipeline.Stages.InventoryCheckerTest do
  use ExUnit.Case
  alias OrderProcessing.Domain.Order
  alias OrderProcessing.Pipeline.Stages.InventoryChecker

  describe "check/1" do
    test "passes when items are in stock" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 2, price: 29.99}],
        total: 59.98,
        status: :validated
      }

      assert {:ok, checked_order} = InventoryChecker.check(order)
      assert checked_order.status == :inventory_checked
      assert checked_order.metadata[:inventory_checked_at]
    end

    test "fails when product is out of stock" do
      order = %Order{
        id: "ORDER-002",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-OUT-OF-STOCK", quantity: 1, price: 49.99}],
        total: 49.99,
        status: :validated
      }

      assert {:error, reason} = InventoryChecker.check(order)
      assert reason =~ "not available"
      assert reason =~ "PROD-OUT-OF-STOCK"
    end

    test "fails when quantity exceeds stock" do
      order = %Order{
        id: "ORDER-003",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-LOW-STOCK", quantity: 10, price: 29.99}],
        total: 299.90,
        status: :validated
      }

      assert {:error, reason} = InventoryChecker.check(order)
      assert reason =~ "not available"
    end

    test "handles multiple items with mixed availability" do
      order = %Order{
        id: "ORDER-004",
        customer_id: "CUST-123",
        items: [
          %Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99},
          %Order.OrderItem{product_id: "PROD-OUT-OF-STOCK", quantity: 1, price: 49.99}
        ],
        total: 79.98,
        status: :validated
      }

      assert {:error, reason} = InventoryChecker.check(order)
      assert reason =~ "PROD-OUT-OF-STOCK"
    end
  end
end
