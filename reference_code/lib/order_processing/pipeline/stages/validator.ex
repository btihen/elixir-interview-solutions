defmodule OrderProcessing.Pipeline.Stages.Validator do
  @moduledoc """
  Validates order data before processing.

  Ensures all required fields are present and valid before the order
  proceeds to the next stage.
  """

  alias OrderProcessing.Domain.Order

  @required_fields [:id, :customer_id, :items, :total]

  @doc """
  Validates an order's data.

  Returns `{:ok, order}` if valid, or `{:error, reason}` if validation fails.
  """
  @spec validate(Order.t()) :: {:ok, Order.t()} | {:error, String.t()}
  def validate(%Order{} = order) do
    with :ok <- validate_required_fields(order),
         :ok <- validate_items(order.items),
         :ok <- validate_total(order.total) do
      {:ok, Order.update_status(order, :validated)}
    end
  end

  defp validate_required_fields(order) do
    missing_fields =
      @required_fields
      |> Enum.filter(fn field ->
        value = Map.get(order, field)
        is_nil(value) or value == ""
      end)

    case missing_fields do
      [] ->
        :ok
      fields ->
        {:error, "Missing or empty required fields: #{Enum.join(fields, ", ")}"}
    end
  end

  defp validate_items([]) do
    {:error, "Order must contain at least one item"}
  end

  defp validate_items(items) when is_list(items) do
    case Enum.find(items, &invalid_item?/1) do
      nil ->
        :ok
      _invalid_item ->
        {:error, "Invalid item: missing product_id, quantity, or price"}
    end
  end

  defp validate_items(_) do
    {:error, "Items must be a list"}
  end

  defp invalid_item?(%Order.OrderItem{product_id: nil}), do: true
  defp invalid_item?(%Order.OrderItem{quantity: nil}), do: true
  defp invalid_item?(%Order.OrderItem{quantity: qty}) when qty <= 0, do: true
  defp invalid_item?(%Order.OrderItem{price: nil}), do: true
  defp invalid_item?(%Order.OrderItem{price: price}) when price < 0, do: true
  defp invalid_item?(_), do: false

  defp validate_total(total) when is_number(total) and total > 0, do: :ok
  defp validate_total(_), do: {:error, "Total must be a positive number"}
end
