defmodule OrderProcessing.Pipeline.Stages.Fulfillment do
  @moduledoc """
  Prepares orders for fulfillment and shipping.

  Generates shipping labels and prepares warehouse instructions.
  """

  alias OrderProcessing.Domain.Order

  @priority_threshold 500
  @processing_delay_ms 50

  @doc """
  Prepares an order for fulfillment.

  Returns `{:ok, order}` with fulfillment metadata added.
  """
  @spec prepare(Order.t()) :: {:ok, Order.t()}
  def prepare(%Order{total: total} = order) do
    Process.sleep(@processing_delay_ms)

    tracking_number = generate_tracking_number()
    warehouse_location = determine_warehouse(total)

    updated_order =
      order
      |> Order.update_status(:fulfilled)
      |> Order.add_metadata(:tracking_number, tracking_number)
      |> Order.add_metadata(:warehouse, warehouse_location)
      |> Order.add_metadata(:fulfilled_at, DateTime.utc_now())

    {:ok, updated_order}
  end

  defp generate_tracking_number do
    "TRACK-#{System.unique_integer([:positive])}"
  end

  defp determine_warehouse(total) when total > @priority_threshold do
    "WAREHOUSE-PRIORITY"
  end

  defp determine_warehouse(_total) do
    "WAREHOUSE-STANDARD"
  end
end
