defmodule OrderProcessing.Pipeline.Stages.InventoryChecker do
  @moduledoc """
  Checks product availability in inventory.

  Verifies that all items in an order are available in sufficient quantities.
  In a production system, this would query an inventory database or service.
  """

  alias OrderProcessing.Domain.Order

  @doc """
  Checks if all items in the order are available in inventory.

  Returns `{:ok, order}` if all items are available, or `{:error, reason}` if not.
  """
  @spec check(Order.t()) :: {:ok, Order.t()} | {:error, String.t()}
  def check(%Order{items: items} = order) do
    case find_unavailable_items(items) do
      [] ->
        updated_order =
          order
          |> Order.update_status(:inventory_checked)
          |> Order.add_metadata(:inventory_checked_at, DateTime.utc_now())

        {:ok, updated_order}

      unavailable_items ->
        product_ids = Enum.map(unavailable_items, & &1.product_id)
        {:error, "Products not available in sufficient quantity: #{Enum.join(product_ids, ", ")}"}
    end
  end

  defp find_unavailable_items(items) do
    Enum.reject(items, fn item ->
      available_stock = get_stock_level(item.product_id)
      available_stock >= item.quantity
    end)
  end

  defp get_stock_level(product_id) do
    case product_id do
      "PROD-OUT-OF-STOCK" -> 0
      "PROD-LOW-STOCK" -> 5
      _ -> 100
    end
  end
end
