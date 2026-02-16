defmodule OrderProcessing.Pipeline.Stages do
  @moduledoc """
  Convenience module for accessing all pipeline stages.
  """

  alias OrderProcessing.Pipeline.Stages.{
    Fulfillment,
    InventoryChecker,
    Notifier,
    PaymentProcessor,
    Validator
  }

  defdelegate validate(order), to: Validator
  defdelegate check(order), to: InventoryChecker
  defdelegate process(order), to: PaymentProcessor
  defdelegate prepare(order), to: Fulfillment
  defdelegate send_confirmation(order), to: Notifier
end
