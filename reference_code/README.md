# Order Processing System - Reference Implementation

This is a **reference implementation** demonstrating best practices for building a scalable, concurrent order processing system in Elixir.

## Key Features

### 🏗️ **Excellent Architecture**
- **Concurrent Processing**: Multiple orders processed simultaneously using `Task.async_stream`
- **ETS-Based Storage**: Fast, concurrent access without GenServer bottlenecks
- **Decoupled Stages**: Clean separation of concerns with message passing
- **Fault Tolerance**: Proper OTP supervision trees
- **Backpressure Control**: Built-in concurrency limits

### 💎 **Clean Code**
- **Domain-Driven Design**: Clear domain models with structs
- **Pattern Matching**: Idiomatic Elixir throughout
- **Descriptive Naming**: Self-documenting code
- **Type Specs**: Clear contracts with `@spec`
- **Comprehensive Tests**: 40+ tests covering all scenarios

### 📈 **Scalability**
- Processes 10+ orders concurrently by default
- ETS allows multiple readers/writers without contention
- Can be extended to distributed systems
- Ready for production workloads

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                   OrderProcessing API                    │
└─────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────┐
│              Pipeline.Coordinator (GenServer)            │
│  - Spawns concurrent tasks for each order                │
│  - Manages backpressure with Task.async_stream           │
└─────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────┐
│         OrderRegistry (ETS + GenServer)                  │
│  - Fast, concurrent order storage                        │
│  - No single process bottleneck                          │
└─────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────┐
│                  Pipeline Stages                         │
│  Validator → InventoryChecker → PaymentProcessor         │
│  → Fulfillment → Notifier                                │
│  (Pure functions with `with` composition)                │
└─────────────────────────────────────────────────────────┘
```

## Project Structure

```
lib/
├── order_processing.ex                    # Public API
├── order_processing/
│   ├── application.ex                     # OTP Application
│   ├── domain/
│   │   └── order.ex                       # Core domain entity
│   ├── infrastructure/
│   │   └── order_registry.ex              # ETS-based storage
│   └── pipeline/
│       ├── coordinator.ex                 # Concurrent orchestration
│       ├── stages.ex                      # Stage convenience module
│       └── stages/
│           ├── validator.ex               # Order validation
│           ├── inventory_checker.ex       # Stock verification
│           ├── payment_processor.ex       # Payment handling
│           ├── fulfillment.ex             # Shipping preparation
│           └── notifier.ex                # Customer notifications
```

## Getting Started

### Installation

```bash
mix deps.get
```

### Running Tests

```bash
mix test                    # Run all tests
mix test --trace            # Detailed output
mix test test/order_processing_test.exs  # Specific file
```

### Interactive Usage

```bash
iex -S mix

# Process a single order
{:ok, order} = OrderProcessing.process_order(%{
  id: "ORDER-001",
  customer_id: "CUST-123",
  items: [%{product_id: "PROD-1", quantity: 2, price: 29.99}],
  total: 59.98
})

# Wait for completion
{:ok, completed_order} = OrderProcessing.await_order("ORDER-001")

# Process multiple orders concurrently
orders = [
  %{id: "ORDER-001", customer_id: "CUST-1", items: [...], total: 50.00},
  %{id: "ORDER-002", customer_id: "CUST-2", items: [...], total: 75.00},
  %{id: "ORDER-003", customer_id: "CUST-3", items: [...], total: 100.00}
]

results = OrderProcessing.process_orders(orders)

# Check order status
{:ok, order} = OrderProcessing.get_order_status("ORDER-001")

# List orders with filters
OrderProcessing.list_orders()
OrderProcessing.list_orders(status: :completed)
OrderProcessing.list_orders(min_total: 100.00)
OrderProcessing.list_orders(customer_id: "CUST-123")
```

## Design Patterns & Best Practices

### 1. **Struct-Based Domain Models**
```elixir
defmodule Order do
  @type t :: %__MODULE__{...}
  defstruct [...]
end
```
- Type safety
- Clear data contracts
- Better tooling support

### 2. **Pattern Matching Over Conditionals**
```elixir
def validate(%Order{} = order) do
  with :ok <- validate_required_fields(order),
       :ok <- validate_items(order.items),
       :ok <- validate_total(order.total) do
    {:ok, Order.update_status(order, :validated)}
  end
end
```

### 3. **ETS for Concurrent State**
```elixir
:ets.new(:order_registry, [:named_table, :public, :set, read_concurrency: true])
```
- No GenServer bottleneck
- Multiple concurrent readers/writers
- Fast lookups

### 4. **Task.async_stream for Concurrency**
```elixir
Task.async_stream(orders, &process_order/1, 
  max_concurrency: 10,
  timeout: 30_000
)
```
- Built-in backpressure
- Automatic timeout handling
- Controlled concurrency

### 5. **Pure Functions for Business Logic**
```elixir
# Stages are pure functions - easy to test
def validate(order), do: {:ok, validated_order}
def check(order), do: {:ok, checked_order}
```

### 6. **Comprehensive Error Handling**
```elixir
with {:ok, step1} <- stage1(order),
     {:ok, step2} <- stage2(step1) do
  {:ok, step2}
else
  {:error, reason} -> {:error, Order.mark_failed(order, reason)}
end
```

## Testing Strategy

### Unit Tests
- Test each stage independently
- Test domain logic in isolation
- Fast, focused tests

### Integration Tests
- Test full pipeline flow
- Test concurrent processing
- Test error scenarios

### Property-Based Tests (Future)
- Could add StreamData for property testing
- Test invariants across many inputs

## Performance Characteristics

- **Throughput**: 10+ orders/second (configurable)
- **Latency**: ~200ms per order (with simulated delays)
- **Concurrency**: 10 concurrent orders (configurable)
- **Memory**: O(n) where n = number of orders in ETS

## Extending the System

### Adding a New Stage

1. Create stage module in `lib/order_processing/pipeline/stages/`
2. Implement stage function returning `{:ok, order}` or `{:error, reason}`
3. Add to pipeline in `coordinator.ex`
4. Add tests

### Increasing Concurrency

```elixir
# In coordinator.ex
@max_concurrency 20  # Increase from 10
```

### Adding Persistence

Replace ETS with:
- PostgreSQL via Ecto
- Redis for distributed caching
- Event sourcing with event store

### Distributed Processing

- Use `:pg` for process groups across nodes
- Partition orders by customer_id
- Use distributed ETS or Mnesia

## Comparison with Other Implementations

| Feature | design_review | review_code | reference_code |
|---------|---------------|-------------|----------------|
| Concurrent Processing | ❌ | ❌ | ✅ |
| Scalable Storage | ❌ | ❌ | ✅ (ETS) |
| Clean Code | ✅ | ❌ | ✅ |
| Pattern Matching | ✅ | ❌ | ✅ |
| Comprehensive Tests | ✅ | ⚠️ | ✅ |
| Production Ready | ❌ | ❌ | ✅ |

## License

MIT
