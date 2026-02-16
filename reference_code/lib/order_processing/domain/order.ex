defmodule OrderProcessing.Domain.Order do
  @moduledoc """
  Core Order domain entity.

  Represents an order throughout its lifecycle in the processing pipeline.
  Uses a struct for type safety and clear data contracts.
  """

  @type status ::
          :pending
          | :validated
          | :inventory_checked
          | :payment_processed
          | :fulfilled
          | :completed
          | :failed

  @type t :: %__MODULE__{
          id: String.t(),
          customer_id: String.t(),
          items: [OrderItem.t()],
          total: Decimal.t() | float(),
          status: status(),
          error: String.t() | nil,
          metadata: map(),
          inserted_at: DateTime.t(),
          updated_at: DateTime.t()
        }

  defstruct [
    :id,
    :customer_id,
    :items,
    :total,
    status: :pending,
    error: nil,
    metadata: %{},
    inserted_at: nil,
    updated_at: nil
  ]

  defmodule OrderItem do
    @moduledoc """
    Represents a single item in an order.
    """

    @type t :: %__MODULE__{
            product_id: String.t(),
            quantity: pos_integer(),
            price: float()
          }

    defstruct [:product_id, :quantity, :price]

    @doc """
    Creates a new OrderItem from a map.
    """
    def new(attrs) when is_map(attrs) do
      %__MODULE__{
        product_id: attrs[:product_id] || attrs["product_id"],
        quantity: attrs[:quantity] || attrs["quantity"],
        price: attrs[:price] || attrs["price"]
      }
    end
  end

  @doc """
  Creates a new order from raw data.

  Normalizes both atom and string keys for flexibility at system boundaries.
  """
  @spec new(map()) :: t()
  def new(attrs) when is_map(attrs) do
    now = DateTime.utc_now()

    %__MODULE__{
      id: attrs[:id] || attrs["id"],
      customer_id: attrs[:customer_id] || attrs["customer_id"],
      items: parse_items(attrs[:items] || attrs["items"] || []),
      total: attrs[:total] || attrs["total"],
      status: :pending,
      metadata: %{},
      inserted_at: now,
      updated_at: now
    }
  end

  @doc """
  Updates the order status and timestamp.
  """
  @spec update_status(t(), status()) :: t()
  def update_status(%__MODULE__{} = order, new_status) when is_atom(new_status) do
    %{order | status: new_status, updated_at: DateTime.utc_now()}
  end

  @doc """
  Marks the order as failed with an error message.
  """
  @spec mark_failed(t(), String.t()) :: t()
  def mark_failed(%__MODULE__{} = order, error_message) when is_binary(error_message) do
    %{order | status: :failed, error: error_message, updated_at: DateTime.utc_now()}
  end

  @doc """
  Adds metadata to the order.
  """
  @spec add_metadata(t(), atom(), any()) :: t()
  def add_metadata(%__MODULE__{} = order, key, value) do
    %{order | metadata: Map.put(order.metadata, key, value), updated_at: DateTime.utc_now()}
  end

  @doc """
  Validates that an order has all required fields.
  """
  @spec valid?(t()) :: boolean()
  def valid?(%__MODULE__{id: id, customer_id: cust, items: [_ | _], total: total})
      when is_binary(id) and id != "" and
           is_binary(cust) and cust != "" and
           is_number(total) and total > 0 do
    true
  end

  def valid?(_), do: false

  defp parse_items(items) when is_list(items) do
    Enum.map(items, &OrderItem.new/1)
  end

  defp parse_items(_), do: []
end
