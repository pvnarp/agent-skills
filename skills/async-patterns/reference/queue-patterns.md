# Queue Patterns Reference

Quick-reference tables for message queue selection, delivery guarantees, and async messaging patterns.

## Message Queue Comparison

| Feature | Redis Streams | RabbitMQ | Kafka | SQS |
|---------|--------------|----------|-------|-----|
| **Type** | In-memory stream | Message broker | Distributed log | Managed queue |
| **Throughput** | ~1M msg/s (single node) | ~50K msg/s | ~1M+ msg/s (cluster) | ~3K msg/s (standard), ~70K (FIFO batch) |
| **Ordering** | Per-stream FIFO | Per-queue FIFO | Per-partition FIFO | Best-effort (standard), FIFO available |
| **Retention** | Configurable (memory-bound) | Until consumed + ack | Time/size-based (days/weeks) | 4 days default, up to 14 days |
| **Replay** | Yes (by ID) | No (consumed = gone) | Yes (offset-based) | No |
| **Consumer groups** | Yes | Yes (competing consumers) | Yes (native) | Competing consumers via visibility timeout |
| **Max message size** | ~512MB (practical: keep small) | ~128MB (default) | 1MB default (configurable) | 256KB (extended: 2GB via S3) |
| **Persistence** | Optional (RDB/AOF) | Disk-backed | Disk-backed, replicated | Fully managed, replicated |
| **Ops burden** | Low-medium | Medium | High | None |
| **Best for** | Low-latency jobs, already have Redis | Complex routing, reliable delivery | High-throughput event streaming, replay | Simple queues, no infra management |

## Messaging Topology Patterns

### Point-to-Point (Work Queue)

```
Producer --> [Queue] --> Consumer A
                    --> Consumer B  (competing consumers, one gets each message)
```

- One message processed by exactly one consumer
- Load balances across consumers
- Use for: background jobs, task distribution, email sending

### Pub/Sub (Fan-Out)

```
Publisher --> [Topic/Exchange] --> Queue A --> Subscriber A
                              --> Queue B --> Subscriber B
                              --> Queue C --> Subscriber C
```

- Every subscriber gets a copy of every message
- Subscribers are independent
- Use for: event notification, audit trails, cross-service sync

### Topic-Based Routing

```
Publisher --> [Exchange]
               |-- routing key: order.created --> Queue A (order processing)
               |-- routing key: order.*       --> Queue B (order audit)
               |-- routing key: *.created     --> Queue C (all creation events)
```

- Messages routed based on topic/routing key patterns
- Subscribers receive only messages matching their filter
- Use for: selective event consumption, domain-scoped listeners

### Fan-In (Aggregation)

```
Producer A --> [Queue] --> Consumer (aggregates from multiple sources)
Producer B -->
Producer C -->
```

- Multiple producers, single logical consumer
- Use for: log aggregation, metrics collection, data ingestion

### Request-Reply

```
Requester --> [Request Queue] --> Worker
          <-- [Reply Queue]   <--
```

- Async RPC with correlation ID to match replies to requests
- Use for: long-running operations with eventual result needed

## Delivery Guarantee Tradeoffs

| Guarantee | How It Works | Failure Behavior | Performance | Use Cases |
|-----------|-------------|------------------|-------------|-----------|
| **At-most-once** | Fire and forget, no ack | Message lost on failure | Fastest | Metrics, analytics, logging where gaps are tolerable |
| **At-least-once** | Ack after processing, redeliver on failure | Duplicates possible | Medium | Most business operations (with idempotent consumers) |
| **Exactly-once** | Transactional produce + consume with dedup | Correct but complex/slow | Slowest | Financial transactions, inventory (often simulated via at-least-once + dedup) |

### Exactly-once implementation approaches

| Approach | Mechanism | Tradeoff |
|----------|-----------|----------|
| Transactional outbox | Write message + business data in same DB transaction, poller/CDC publishes | Requires outbox table, polling lag |
| Idempotency key | Consumer checks processed-ID table before acting | Requires dedup store, extra read per message |
| Kafka transactions | Producer transactions + consumer read-committed | Kafka-only, higher latency |
| Database as queue | Use DB table as queue with row-level locking | Simple but limited throughput, polling-based |

## Dead Letter Queue Patterns

| Pattern | When to Use | Implementation |
|---------|-------------|----------------|
| **Max retries exceeded** | Message fails N times | Counter in message metadata, move to DLQ after threshold |
| **TTL expired** | Message too old to be relevant | Set per-message or per-queue TTL, expired messages route to DLQ |
| **Schema invalid** | Message doesn't match expected format | Validate on consume, reject invalid to DLQ immediately (no retry) |
| **Poison message** | Message crashes consumer every time | Detect redelivery count, move to DLQ before it blocks the queue |

### DLQ operational checklist

- [ ] DLQ exists for every production queue
- [ ] Alerts fire when DLQ depth > 0
- [ ] DLQ messages include: original message, error reason, source queue, timestamp, retry count
- [ ] Tooling exists to inspect, replay, or purge DLQ messages
- [ ] DLQ has its own retention policy (don't keep dead letters forever)
- [ ] Replaying from DLQ is idempotent (safe to replay multiple times)

## Backpressure Handling Strategies

| Strategy | How It Works | When to Use |
|----------|-------------|-------------|
| **Bounded queue** | Reject or block producers when queue is full | Producer can handle rejection (HTTP 429, retry later) |
| **Rate limiting** | Limit consumer pull rate or producer push rate | Protect downstream systems from overload |
| **Load shedding** | Drop low-priority messages when overloaded | System has priority tiers, some messages are expendable |
| **Autoscaling consumers** | Add consumers based on queue depth | Cloud environments, queue depth is the scaling signal |
| **Credit-based flow** | Consumer tells producer how many messages it can handle | RabbitMQ credit flow, TCP-style flow control |
| **Buffering with spillover** | Buffer in memory, spill to disk when memory fills | Burst tolerance without message loss |
| **Throttled batching** | Batch N messages, process as group, control batch rate | High-throughput systems, batch-friendly consumers |

### Backpressure detection signals

- Queue depth growing over time
- Consumer lag increasing
- Processing latency increasing
- Memory usage on broker climbing
- Consumer error rate spiking (overloaded downstream)

## Idempotency Implementation Patterns

| Pattern | Mechanism | Best For |
|---------|-----------|----------|
| **Idempotency key table** | Store message ID in a `processed_messages` table; check before processing | General purpose, works with any datastore |
| **Upsert on natural key** | Use business key (order_id, user_id + action) for upsert instead of insert | Database writes where a natural unique key exists |
| **Conditional write** | Write only if version/ETag matches expected value | Optimistic concurrency, distributed state |
| **Deduplication window** | Store recent message IDs in Redis with TTL, reject duplicates | High-throughput systems where permanent storage is too slow |
| **Naturally idempotent ops** | Design operations so repeating them has no additional effect (SET vs INCREMENT) | When you control the operation semantics |

### Idempotency decision tree

```
Is the operation naturally idempotent? (SET, PUT, DELETE by ID)
  YES --> No extra work needed
  NO  --> Can you redesign it to be? (INCREMENT --> SET to computed value)
    YES --> Redesign
    NO  --> Use idempotency key
      --> Store processed IDs with TTL (Redis for speed, DB for durability)
      --> Check before processing, record after processing
      --> Handle the check-then-act race with DB unique constraint or CAS
```
