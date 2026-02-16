defmodule OrderProcessing.Pipeline.Stages.PaymentProcessor do
  @moduledoc """
  Processes payment for orders.

  Simulates payment processing with a third-party payment gateway.
  In a production system, this would integrate with Stripe, PayPal, etc.
  """

  alias OrderProcessing.Domain.Order

  @transaction_limit 10_000
  @processing_delay_ms 100

  @doc """
  Processes payment for an order.

  Returns `{:ok, order}` if payment succeeds, or `{:error, reason}` if it fails.
  """
  @spec process(Order.t()) :: {:ok, Order.t()} | {:error, String.t()}
  def process(%Order{customer_id: customer_id, total: total} = order) do
    Process.sleep(@processing_delay_ms)

    case authorize_payment(customer_id, total) do
      {:ok, transaction_id} ->
        updated_order =
          order
          |> Order.update_status(:payment_processed)
          |> Order.add_metadata(:transaction_id, transaction_id)
          |> Order.add_metadata(:payment_processed_at, DateTime.utc_now())

        {:ok, updated_order}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp authorize_payment(customer_id, amount) do
    cond do
      customer_id == "CUST-DECLINED" ->
        {:error, "Payment declined by payment processor"}

      customer_id == "CUST-INSUFFICIENT-FUNDS" ->
        {:error, "Insufficient funds in customer account"}

      amount > @transaction_limit ->
        {:error, "Amount $#{amount} exceeds transaction limit of $#{@transaction_limit}"}

      true ->
        transaction_id = generate_transaction_id()
        {:ok, transaction_id}
    end
  end

  defp generate_transaction_id do
    "TXN-#{System.unique_integer([:positive])}"
  end
end
