# Interviewer Guide - Design Review Exercise (`design_review`)

## Exercise Overview

This exercise tests the candidate's ability to identify **architectural and design limitations** in otherwise clean, well-written code. The codebase is intentionally designed with clear code quality but fundamental scalability issues.

## Intentional Design Flaws

### 1. **Single Synchronous Pipeline (Primary Flaw)**
- **What it is**: Orders are processed sequentially through a single GenServer
- **Why it's a problem**:
  - No concurrency - only one order processed at a time
  - Throughput limited to ~1 order per second
  - Cannot scale horizontally
  - Long-running orders block the entire pipeline
- **What we want to hear**:
  - Suggestion to use multiple workers (pooling, Task.async_stream, GenStage, Broadway)
  - Discussion of concurrent processing strategies
  - Understanding of BEAM's concurrency model

### 2. **Tight Coupling Between Stages**
- **What it is**: Pipeline stages directly call each other (synchronous function calls)
- **Why it's a problem**:
  - Stages cannot be independently scaled
  - Failure in one stage crashes the entire pipeline
  - Cannot add stages without modifying existing code
  - No ability to retry individual stages
- **What we want to hear**:
  - Message-passing architecture (GenStage, Broadway, or custom GenServer communication)
  - Decoupling through events/messages
  - Independent supervision of each stage

### 3. **No Backpressure Handling**
- **What it is**: System accepts all incoming orders without rate limiting
- **Why it's a problem**:
  - Memory exhaustion under high load
  - Process mailbox overflow
  - No graceful degradation
- **What we want to hear**:
  - GenStage/Broadway for backpressure
  - Queue depth monitoring
  - Circuit breaker pattern
  - Rate limiting strategies

### 4. **State Bottleneck**
- **What it is**: All order state stored in a single GenServer
- **Why it's a problem**:
  - Single point of contention
  - Cannot distribute across nodes
  - Memory grows unbounded
  - Restart loses all state
- **What we want to hear**:
  - ETS tables for shared state
  - Distributed state strategies
  - State partitioning
  - Persistence considerations

### 5. **No Retry Mechanism**
- **What it is**: Transient failures (network, timeout) cause permanent order failure
- **Why it's a problem**:
  - Poor resilience
  - Lost revenue on temporary issues
  - No exponential backoff
- **What we want to hear**:
  - Retry with backoff
  - Dead letter queue
  - Idempotency considerations
  - Compensation/rollback strategies

### 6. **No Data Collection Infrastructure**
- **What it is**: System only accepts data through Mix tasks or manual API calls
- **Why it's a problem**:
  - Cannot safely ingest data from external sources automatically
  - No validation pipeline for incoming data
  - No support for batch processing or scheduled imports
  - Cannot integrate with data warehouses, partner APIs, or file systems
  - Manual data entry doesn't scale
- **What we want to hear**:
  - Broadway or GenStage for data ingestion pipelines
  - File watchers or scheduled jobs (Oban, Quantum)
  - Data validation and transformation layers
  - Support for multiple data formats (CSV, JSON, XML, etc.)
  - Error handling for malformed data
  - Idempotency and deduplication strategies
  - Integration points for external systems

### 7. **No Robust Queueing Infrastructure**
- **What it is**: Orders processed in-memory with no persistent queue
- **Why it's a problem**:
  - Work lost on system restart or crash
  - Cannot distribute work across multiple nodes/consumers
  - No priority queuing or job scheduling
  - Cannot handle traffic spikes gracefully
  - No visibility into queue depth or processing rates
- **What we want to hear**:
  - **RabbitMQ** - Robust, battle-tested message broker with persistence and clustering
  - **Oban** - Low-setup Elixir job queue using PostgreSQL (great for starting simple)
  - **Broadway with SQS/Kafka** - For cloud-native or high-throughput scenarios
  - Multiple consumers for horizontal scaling
  - Persistent storage for work items
  - Dead letter queues for failed jobs
  - Job prioritization and scheduling
  - Monitoring and observability (queue depth, processing rates)

## Evaluation Criteria

### Excellent (Senior Level)
- Identifies 6-7 design flaws independently
- Proposes concrete solutions with trade-offs
- Discusses production concerns (monitoring, observability, deployment)
- Suggests appropriate libraries (GenStage, Broadway, Oban, RabbitMQ)
- Understands distributed systems challenges
- Recognizes need for data collection and queueing infrastructure
- Can sketch out improved architecture with multiple consumers

### Good (Mid-Level)
- Identifies 2-3 major design flaws
- Proposes reasonable solutions
- Understands concurrency basics
- Recognizes scalability issues
- May need prompting for some issues

### Needs Improvement
- Only identifies 0-1 design flaw
- Focuses on code style rather than architecture
- Proposes solutions without understanding trade-offs
- Doesn't recognize scalability concerns

## Interview Flow

### Phase 1: Review (15-20 min)
- Give candidate time to read the code
- Ask them to identify architectural concerns
- Let them explore the codebase

### Phase 2: Discussion (15-20 min)
- "What would happen under high load?"
- "How would you scale this to handle 1000 orders/sec?"
- "What happens if a payment service is temporarily down?"
- "How would you deploy this across multiple nodes?"
- "How would you enable automated data collection from external sources?"
- "How would you ensure work isn't lost during deployments or crashes?"
- "How would you add multiple consumers to process orders faster?"

### Phase 3: Design (10-15 min)
- "Sketch out an improved architecture"
- "What libraries or patterns would you use?"
- "What are the trade-offs of your approach?"

## Prompting Questions (if needed)

If candidate is stuck:
- "How many orders can this system process simultaneously?"
- "What happens if order processing takes 5 seconds?"
- "How would you add a second payment processor?"
- "What if we need to process 10,000 orders during a flash sale?"
- "How would you import orders from a CSV file or partner API?"
- "What happens to pending orders if the system restarts?"
- "How would you add more workers to process orders faster?"

## Red Flags

- Focuses only on code style (variable names, formatting)
- Suggests premature optimization without identifying real issues
- Proposes overly complex solutions (microservices, Kafka) for simple problems
- Cannot explain trade-offs of their suggestions
- Doesn't understand BEAM concurrency model

## Green Flags

- Asks clarifying questions about requirements
- Discusses trade-offs explicitly
- Suggests incremental improvements
- Understands when simple solutions are appropriate
- Mentions monitoring and observability
- Considers operational concerns
