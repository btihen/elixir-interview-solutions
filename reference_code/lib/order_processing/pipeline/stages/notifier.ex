defmodule OrderProcessing.Pipeline.Stages.Notifier do
  @moduledoc """
  Sends notifications to customers about their orders.

  Simulates sending email confirmations and SMS notifications.
  In a production system, this would integrate with email services like SendGrid.
  """

  require Logger
  alias OrderProcessing.Domain.Order

  @processing_delay_ms 50

  @doc """
  Sends order confirmation notification to the customer.

  Returns `{:ok, order}` after sending the notification.
  """
  @spec send_confirmation(Order.t()) :: {:ok, Order.t()}
  def send_confirmation(%Order{} = order) do
    Process.sleep(@processing_delay_ms)

    email_content = build_confirmation_email(order)
    send_email(order.customer_id, email_content)

    updated_order =
      order
      |> Order.add_metadata(:notification_sent, true)
      |> Order.add_metadata(:notification_sent_at, DateTime.utc_now())

    {:ok, updated_order}
  end

  defp build_confirmation_email(order) do
    """
    Order Confirmation

    Order ID: #{order.id}
    Customer: #{order.customer_id}
    Total: $#{format_currency(order.total)}
    Status: #{order.status}
    Tracking: #{order.metadata[:tracking_number]}

    Thank you for your order!
    """
  end

  defp send_email(customer_id, content) do
    Logger.info("Sending confirmation email to customer #{customer_id}")
    Logger.debug("Email content: #{content}")
    :ok
  end

  defp format_currency(amount) when is_float(amount) do
    :erlang.float_to_binary(amount, decimals: 2)
  end

  defp format_currency(amount), do: to_string(amount)
end
