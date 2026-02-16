defmodule OrderProcessing.Domain.OrderTest do
  use ExUnit.Case
  alias OrderProcessing.Domain.Order

  describe "new/1" do
    test "creates order from map with atom keys" do
      data = %{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 29.99
      }

      order = Order.new(data)
      assert order.id == "ORDER-001"
      assert order.customer_id == "CUST-123"
      assert order.status == :pending
      assert order.inserted_at
      assert length(order.items) == 1
    end

    test "creates order from map with string keys" do
      data = %{
        "id" => "ORDER-002",
        "customer_id" => "CUST-456",
        "items" => [%{"product_id" => "PROD-1", "quantity" => 2, "price" => 19.99}],
        "total" => 39.98
      }

      order = Order.new(data)
      assert order.id == "ORDER-002"
      assert order.customer_id == "CUST-456"
      assert length(order.items) == 1
    end
  end

  describe "update_status/2" do
    test "updates order status and timestamp" do
      order = %Order{id: "ORDER-001", status: :pending, inserted_at: DateTime.utc_now()}
      Process.sleep(10)

      updated = Order.update_status(order, :validated)
      assert updated.status == :validated
      assert DateTime.compare(updated.updated_at, order.inserted_at) == :gt
    end
  end

  describe "mark_failed/2" do
    test "marks order as failed with error message" do
      order = %Order{id: "ORDER-001", status: :pending}
      failed = Order.mark_failed(order, "Payment declined")

      assert failed.status == :failed
      assert failed.error == "Payment declined"
      assert failed.updated_at
    end
  end

  describe "add_metadata/3" do
    test "adds metadata to order" do
      order = %Order{id: "ORDER-001"}
      updated = Order.add_metadata(order, :tracking_number, "TRACK-123")

      assert updated.metadata[:tracking_number] == "TRACK-123"
      assert updated.updated_at
    end

    test "preserves existing metadata" do
      order = %Order{id: "ORDER-001", metadata: %{existing: "value"}}
      updated = Order.add_metadata(order, :new_key, "new_value")

      assert updated.metadata[:existing] == "value"
      assert updated.metadata[:new_key] == "new_value"
    end
  end

  describe "valid?/1" do
    test "returns true for valid order" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 29.99
      }

      assert Order.valid?(order)
    end

    test "returns false when id is missing" do
      order = %Order{
        id: nil,
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 29.99
      }

      refute Order.valid?(order)
    end

    test "returns false when items are empty" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [],
        total: 29.99
      }

      refute Order.valid?(order)
    end

    test "returns false when total is zero or negative" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 0
      }

      refute Order.valid?(order)
    end
  end
end
