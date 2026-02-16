defmodule OrderProcessing.Application do
  @moduledoc """
  The OrderProcessing Application.

  Starts the supervision tree with a scalable, fault-tolerant architecture:
  - OrderRegistry: ETS-based order storage
  - OrderWorkerSupervisor: Dynamic supervisor for concurrent order processing
  - PipelineCoordinator: Coordinates the processing pipeline
  """
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {OrderProcessing.Infrastructure.OrderRegistry, []},
      {Task.Supervisor, name: OrderProcessing.OrderWorkerSupervisor},
      {OrderProcessing.Pipeline.Coordinator, []}
    ]

    opts = [
      strategy: :one_for_one,
      name: OrderProcessing.Supervisor,
      max_restarts: 3,
      max_seconds: 5
    ]
    Supervisor.start_link(children, opts)
  end
end
