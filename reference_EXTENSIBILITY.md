# Extensibility Guide - Reference Implementation

This document explains how the reference implementation can be extended for production use cases.

## Command-Line Interface

The reference implementation includes a Mix task for processing orders from the command line:

```bash
# Process a single order
mix order.process --id ORDER-123 --customer CUST-456 \
  --items "PROD-1:2:29.99,PROD-2:1:49.99" --total 109.97

# Process from JSON file
mix order.process --file orders.json

# Process from JSON string
mix order.process --json '{"id":"ORDER-123",...}'
```

This demonstrates how to extend the system for:
- **CLI-based data ingestion**
- **Batch file processing**
- **Integration with external systems**
- **Scheduled job execution**

## Backpressure Handling

The reference implementation uses `Task.async_stream/3` which provides **built-in backpressure**:

```elixir
# In Coordinator.handle_call({:process_orders, orders}, _from, state)
orders
|> Task.async_stream(
  fn order_data -> process_order_pipeline(order) end,
  max_concurrency: @max_concurrency,  # Limits concurrent workers
  timeout: 30_000
)
```

**How backpressure works:**
- `max_concurrency` limits the number of concurrent tasks
- The stream blocks when max concurrent tasks are running
- New work waits until a slot becomes available
- Prevents memory exhaustion from unbounded concurrency

**Configuration:**
```elixir
# In config/config.exs
config :order_processing,
  max_concurrency: 10,  # Adjust based on system capacity
  poll_interval: 100
```

## Extending for Production

### 1. Add Persistent Queue (Oban)

**Low-setup option using PostgreSQL:**

```elixir
# mix.exs
{:oban, "~> 2.17"}

# config/config.exs
config :my_app, Oban,
  repo: MyApp.Repo,
  queues: [orders: 10],  # 10 concurrent workers
  plugins: [Oban.Plugins.Pruner]

# lib/my_app/workers/order_worker.ex
defmodule MyApp.Workers.OrderWorker do
  use Oban.Worker, queue: :orders, max_attempts: 3

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"order_data" => order_data}}) do
    case OrderProcessing.process_order(order_data) do
      {:ok, _order} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end
end

# Enqueue orders
%{order_data: order_data}
|> MyApp.Workers.OrderWorker.new()
|> Oban.insert()
```

**Benefits:**
- ✅ Persistent queue (survives restarts)
- ✅ Automatic retries with backoff
- ✅ Multiple workers for horizontal scaling
- ✅ Built-in monitoring and observability
- ✅ Low setup (just PostgreSQL)

### 2. Add Message Broker (RabbitMQ)

**For distributed systems:**

```elixir
# mix.exs
{:broadway_rabbitmq, "~> 0.8"}

# lib/my_app/order_processor.ex
defmodule MyApp.OrderProcessor do
  use Broadway

  def start_link(_opts) do
    Broadway.start_link(__MODULE__,
      name: __MODULE__,
      producer: [
        module: {BroadwayRabbitMQ.Producer,
          queue: "orders",
          connection: [host: "localhost"],
          qos: [prefetch_count: 50]
        }
      ],
      processors: [
        default: [
          concurrency: 10,  # 10 concurrent processors
          max_demand: 5
        ]
      ]
    )
  end

  @impl true
  def handle_message(_, message, _) do
    order_data = Jason.decode!(message.data)

    case OrderProcessing.process_order(order_data) do
      {:ok, _order} -> message
      {:error, _reason} -> Broadway.Message.failed(message, "processing_failed")
    end
  end
end
```

**Benefits:**
- ✅ Distributed work queues
- ✅ Multiple consumers across nodes
- ✅ Built-in backpressure
- ✅ Dead letter queues
- ✅ Message persistence

### 3. Add File Watching (Broadway + FileSystem)

**For automated file ingestion:**

```elixir
# mix.exs
{:file_system, "~> 1.0"}

# lib/my_app/file_watcher.ex
defmodule MyApp.FileWatcher do
  use GenServer

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  def init(opts) do
    watch_dir = Keyword.get(opts, :watch_dir, "/data/orders")
    {:ok, watcher_pid} = FileSystem.start_link(dirs: [watch_dir])
    FileSystem.subscribe(watcher_pid)
    {:ok, %{watcher: watcher_pid, watch_dir: watch_dir}}
  end

  def handle_info({:file_event, _watcher, {path, events}}, state) do
    if :created in events and String.ends_with?(path, ".json") do
      process_file(path)
    end
    {:noreply, state}
  end

  defp process_file(path) do
    case File.read(path) do
      {:ok, content} ->
        case Jason.decode(content) do
          {:ok, order_data} ->
            OrderProcessing.process_order(order_data)
            File.rm(path)  # Remove processed file
          {:error, _} ->
            File.rename(path, path <> ".error")
        end
      {:error, _} ->
        :error
    end
  end
end
```

### 4. Add Scheduled Jobs (Quantum)

**For periodic data collection:**

```elixir
# mix.exs
{:quantum, "~> 3.5"}

# config/config.exs
config :my_app, MyApp.Scheduler,
  jobs: [
    # Every hour, fetch orders from external API
    {"0 * * * *", {MyApp.Jobs.FetchOrders, :run, []}},
    # Every 5 minutes, process pending imports
    {"*/5 * * * *", {MyApp.Jobs.ProcessImports, :run, []}}
  ]

# lib/my_app/jobs/fetch_orders.ex
defmodule MyApp.Jobs.FetchOrders do
  def run do
    # Fetch from external API
    {:ok, orders} = ExternalAPI.fetch_orders()
    
    # Process each order
    Enum.each(orders, fn order_data ->
      OrderProcessing.process_order(order_data)
    end)
  end
end
```

## Scaling Strategies

### Horizontal Scaling

**Current implementation supports:**
- Multiple BEAM nodes processing orders concurrently
- ETS tables can be replicated across nodes
- Task.async_stream provides per-node concurrency

**To scale further:**
1. Add persistent queue (Oban/RabbitMQ)
2. Deploy multiple nodes
3. Configure queue consumers on each node
4. Use distributed state (Redis, PostgreSQL)

### Vertical Scaling

**Adjust concurrency limits:**
```elixir
# config/prod.exs
config :order_processing,
  max_concurrency: 50,  # Increase for more powerful machines
  poll_interval: 50
```

## Monitoring & Observability

**Add Telemetry events:**
```elixir
# In Coordinator
:telemetry.execute(
  [:order_processing, :order, :completed],
  %{duration: duration},
  %{order_id: order.id}
)

# Subscribe to events
:telemetry.attach(
  "order-processing-handler",
  [:order_processing, :order, :completed],
  &MyApp.Telemetry.handle_event/4,
  nil
)
```

## Summary

The reference implementation provides:
- ✅ **Concurrent processing** with Task.async_stream
- ✅ **Built-in backpressure** via max_concurrency
- ✅ **CLI extensibility** via Mix tasks
- ✅ **ETS-based state** for fast concurrent access

For production, extend with:
- 🔧 **Oban** - Low-setup persistent queue
- 🔧 **RabbitMQ** - Distributed message broker
- 🔧 **Broadway** - Data ingestion pipelines
- 🔧 **FileSystem** - Automated file watching
- 🔧 **Quantum** - Scheduled jobs

All extensions maintain the core architecture while adding persistence, distribution, and automation capabilities.
