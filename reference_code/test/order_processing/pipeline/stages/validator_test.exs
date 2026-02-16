defmodule OrderProcessing.Pipeline.Stages.ValidatorTest do
  use ExUnit.Case
  alias OrderProcessing.Domain.Order
  alias OrderProcessing.Pipeline.Stages.Validator

  describe "validate/1" do
    test "validates a correct order" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 2, price: 29.99}],
        total: 59.98
      }

      assert {:ok, validated_order} = Validator.validate(order)
      assert validated_order.status == :validated
    end

    test "fails when id is missing" do
      order = %Order{
        id: nil,
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: 29.99
      }

      assert {:error, reason} = Validator.validate(order)
      assert reason =~ "Missing"
      assert reason =~ "id"
    end

    test "fails when items are empty" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [],
        total: 0
      }

      assert {:error, reason} = Validator.validate(order)
      assert reason =~ "at least one item"
    end

    test "fails when item has invalid quantity" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 0, price: 29.99}],
        total: 29.99
      }

      assert {:error, reason} = Validator.validate(order)
      assert reason =~ "Invalid item"
    end

    test "fails when total is not positive" do
      order = %Order{
        id: "ORDER-001",
        customer_id: "CUST-123",
        items: [%Order.OrderItem{product_id: "PROD-1", quantity: 1, price: 29.99}],
        total: -10
      }

      assert {:error, reason} = Validator.validate(order)
      assert reason =~ "positive number"
    end
  end
end
