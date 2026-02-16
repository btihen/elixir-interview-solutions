# Code Review - Design Review Project

**For Interviewer Use Only**

This document analyzes the intentional design flaws in the `design_review` project based on AGENTS.md usage rules.

## Purpose

The `design_review` project has **intentionally poor architectural design** but **clean, well-documented code**. This is designed to test a candidate's ability to identify scalability and architectural issues.

## ✅ What's Good (By Design)

### Clean Code
- ✅ Well-documented with `@moduledoc` and `@doc`
- ✅ Clear function names
- ✅ Pattern matching used appropriately
- ✅ Proper error handling with `{:ok, result}` / `{:error, reason}` tuples
- ✅ Good use of `with` for chaining operations

### Following Best Practices
- ✅ Structs used for domain models
- ✅ Guard clauses where appropriate
- ✅ Comprehensive tests

## ⚠️ Intentional Design Flaws

### 1. **Single Synchronous Pipeline** 🔴 CRITICAL

**Issue:** All orders processed sequentially through a single GenServer

**Location:** `lib/order_processing/pipeline.ex`

**Why It's Bad:**
- Only one order can be processed at a time
- No concurrency or parallelism
- Becomes a bottleneck under load
- Cannot scale horizontally

**What Candidates Should Identify:**
- The GenServer processes orders one at a time via `GenServer.call`
- No use of `Task.async_stream` or concurrent processing
- All stages execute sequentially in the same process

**Expected Solutions:**
- Use `Task.async_stream` for concurrent order processing
- Separate pipeline coordination from order storage
- Use ETS or distributed storage instead of GenServer state
- Implement backpressure control

---

### 2. **State Bottleneck** 🔴 CRITICAL

**Issue:** All order state stored in a single GenServer's memory

**Location:** `lib/order_processing/pipeline.ex:22-24`

```elixir
def init(_opts) do
  {:ok, %{orders: %{}}}
end
```

**Why It's Bad:**
- Single point of contention for all reads/writes
- Cannot distribute across nodes
- Memory grows unbounded
- GenServer becomes a bottleneck for queries

**What Candidates Should Identify:**
- All order lookups require GenServer call
- No concurrent read access
- State not persisted (lost on crash)

**Expected Solutions:**
- Use ETS for concurrent read/write access
- Implement proper state management (Registry, ETS, external DB)
- Separate read and write paths
- Add state cleanup/archival

---

### 3. **Tight Coupling** 🟡 MEDIUM

**Issue:** Pipeline directly calls stage modules

**Location:** `lib/order_processing/pipeline.ex:48-62`

**Why It's Bad:**
- Hard to test stages independently
- Difficult to modify pipeline flow
- Cannot easily add/remove stages
- No stage isolation

**What Candidates Should Identify:**
- Stages are tightly coupled to pipeline
- No abstraction or behavior definition
- Hard-coded stage sequence

**Expected Solutions:**
- Define stage behavior/protocol
- Use configuration for pipeline stages
- Allow dynamic stage composition
- Implement stage isolation

---

### 4. **No Backpressure Control** 🟡 MEDIUM

**Issue:** No mechanism to limit concurrent processing

**Why It's Bad:**
- Can overwhelm system resources
- No graceful degradation
- Cannot handle traffic spikes

**What Candidates Should Identify:**
- No rate limiting
- No queue depth limits
- No circuit breaker pattern

**Expected Solutions:**
- Implement max concurrency limits
- Add queue with bounded capacity
- Use `Task.async_stream` with `:max_concurrency`
- Implement circuit breaker for external services

---

### 5. **No Retry Mechanism** 🟡 MEDIUM

**Issue:** Failed orders are immediately marked as failed

**Why It's Bad:**
- Transient failures become permanent
- No resilience to temporary issues
- Poor user experience

**What Candidates Should Identify:**
- No retry logic for transient failures
- No exponential backoff
- No dead letter queue

**Expected Solutions:**
- Implement retry with exponential backoff
- Distinguish transient vs permanent failures
- Add dead letter queue for failed orders
- Use libraries like `Retry` or implement custom logic

---

### 6. **No Data Collection Infrastructure** 🟡 MEDIUM

**Issue:** System only supports manual order entry via API/Mix

**Why It's Bad:**
- Cannot automatically ingest orders from external systems
- No support for batch imports (CSV, JSON files)
- Cannot integrate with partner APIs or data feeds
- No scheduled data collection jobs
- Manual data entry doesn't scale

**What Candidates Should Identify:**
- Lack of automated data ingestion
- No file processing capabilities
- Missing integration points for external systems
- No batch processing support

**Expected Solutions:**
- Use Broadway for data ingestion pipelines
- Implement file watchers (FileSystem library)
- Add scheduled jobs (Oban, Quantum)
- Create data transformation/validation layer
- Support multiple input formats
- Implement idempotency for duplicate prevention

---

### 7. **No Robust Queueing Infrastructure** 🟡 MEDIUM

**Issue:** Orders processed in-memory with no persistent queue

**Why It's Bad:**
- Work lost on system restart or crash
- Cannot distribute work across multiple nodes/consumers
- No priority queuing or job scheduling
- Cannot handle traffic spikes gracefully
- No visibility into queue depth or processing rates

**What Candidates Should Identify:**
- In-memory processing with no persistence
- Single consumer bottleneck
- No work distribution mechanism
- Missing queue monitoring

**Expected Solutions:**
- **RabbitMQ** - Robust message broker with persistence, clustering, and backpressure
- **Oban** - Low-setup Elixir job queue using PostgreSQL (great starting point)
- **Broadway with SQS/Kafka** - For cloud-native scenarios
- Multiple consumers for horizontal scaling
- Persistent storage for work items
- Dead letter queues for failed jobs
- Job prioritization and scheduling
- Queue monitoring and alerting

---

## Credo Analysis

Running `mix credo --strict` shows the code is clean:
- No warnings
- No code readability issues
- Proper documentation

This reinforces that the **code quality is good** but the **architecture is flawed**.

## Interview Discussion Points

### What We Want to Hear

**Architecture Understanding:**
- "The single GenServer is a bottleneck"
- "Need concurrent processing with Task.async_stream"
- "ETS would provide better concurrent access"
- "No horizontal scalability"

**Scalability Concerns:**
- "Won't handle high load"
- "Memory will grow unbounded"
- "Single point of failure"
- "Cannot distribute across nodes"

**Proposed Solutions:**
- Specific suggestions for concurrent processing
- Understanding of OTP patterns (Task.Supervisor, ETS, Registry)
- Awareness of backpressure and rate limiting
- Knowledge of retry strategies

### Red Flags

- Only focusing on code style issues
- Not identifying the synchronous bottleneck
- Suggesting to add more GenServers without addressing concurrency
- Not understanding the scalability implications

## Comparison with Reference Implementation

| Aspect | design_review | reference_code |
|--------|---------------|----------------|
| Concurrency | ❌ Sequential | ✅ Concurrent (Task.async_stream) |
| State Management | ❌ GenServer map | ✅ ETS |
| Scalability | ❌ Single process | ✅ Distributed-ready |
| Backpressure | ❌ None | ✅ Built-in (Task.async_stream) |
| Data Collection | ❌ Manual only | ✅ Extensible (CLI example) |
| Queueing | ❌ In-memory only | ✅ Extensible for Oban/RabbitMQ |
| Code Quality | ✅ Clean | ✅ Clean |

## Evaluation Criteria

### Excellent (Senior Level)
- Identifies all 7 design flaws
- Proposes specific OTP-based solutions
- Discusses trade-offs and alternatives
- Understands distributed systems implications
- Recognizes need for data collection and queueing infrastructure
- Can explain backpressure handling

### Good (Mid Level)
- Identifies 3-4 design flaws
- Proposes general solutions
- Understands concurrency basics
- Recognizes scalability issues

### Needs Improvement (Junior Level)
- Identifies 1-2 design flaws
- Focuses mainly on code style
- Limited understanding of OTP patterns
- Cannot articulate scalability concerns

## Summary

The `design_review` project is intentionally designed with architectural flaws while maintaining clean code. This tests a candidate's ability to:
1. Distinguish between code quality and architectural quality
2. Identify scalability bottlenecks
3. Propose OTP-based solutions
4. Think about production concerns

The code passes all tests and Credo checks, proving that **good code quality ≠ good architecture**.
