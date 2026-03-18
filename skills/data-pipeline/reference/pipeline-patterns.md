# Pipeline Patterns Reference

Quick-reference tables for pipeline architecture decisions, data quality patterns, and failure recovery.

## ETL vs ELT Comparison

| Dimension | ETL | ELT |
|-----------|-----|-----|
| **Transform location** | External process (before load) | Inside the target warehouse |
| **Data in target** | Clean, transformed only | Raw + transformed (both available) |
| **Compute cost** | Dedicated ETL server/cluster | Warehouse compute (pay per query) |
| **Schema flexibility** | Schema enforced before load | Schema-on-read, more flexible |
| **Debugging** | Harder (raw data not in target) | Easier (raw data available for re-transform) |
| **Replay/reprocess** | Re-extract from source required | Re-transform from raw layer |
| **Latency** | Higher (transform before load) | Lower (load fast, transform later) |
| **Best for** | Legacy warehouses, strict compliance, small-medium data | Modern cloud warehouses (BigQuery, Snowflake, Redshift), large datasets |

### When to use which

| Situation | Choice | Why |
|-----------|--------|-----|
| Cloud data warehouse (Snowflake, BigQuery) | ELT | Warehouse has cheap compute, keep raw data |
| On-prem database with limited capacity | ETL | Don't waste warehouse space/compute on raw data |
| Need to audit raw-to-clean transformation | ELT | Raw data available for comparison |
| Sensitive data that must be scrubbed before storage | ETL | PII never lands in warehouse in raw form |
| Many downstream teams transform differently | ELT | Each team transforms from same raw layer |
| Simple, well-defined transformation | ETL | Less infrastructure, one-step process |

## Batch vs Streaming vs Micro-Batch

| Dimension | Batch | Micro-Batch | Streaming |
|-----------|-------|-------------|-----------|
| **Latency** | Minutes to hours | Seconds to minutes | Milliseconds to seconds |
| **Throughput** | Very high (bulk ops) | High | Medium (per-record overhead) |
| **Complexity** | Low | Medium | High |
| **Failure recovery** | Rerun the batch | Rerun the micro-batch | Checkpointing, offset management |
| **Resource usage** | Bursty (peak during run) | Moderate, periodic | Constant (always running) |
| **Exactly-once** | Easy (delete + reinsert) | Manageable | Hard (requires transactional semantics) |
| **Cost model** | Pay for compute during batch window | Pay for periodic compute | Pay for always-on compute |
| **Backfill** | Natural (parameterize date range) | Possible | Difficult (replay events) |
| **Tools** | Airflow, dbt, Spark batch, cron | Spark Structured Streaming, Flink | Kafka Streams, Flink, Beam |

### When to use which

| Situation | Choice | Why |
|-----------|--------|-----|
| Daily/weekly reports | Batch | Latency not critical, simplest approach |
| Dashboard refresh every few minutes | Micro-batch | Balance of freshness and simplicity |
| Real-time fraud detection | Streaming | Must act on events immediately |
| Data warehouse loading | Batch or micro-batch | Throughput matters more than latency |
| Event-driven microservices | Streaming | Events must propagate quickly |
| Cost-sensitive, low-urgency | Batch | Cheapest, runs only when needed |

## Data Quality Check Patterns

| Check Type | What It Validates | Implementation | When to Run |
|------------|------------------|----------------|-------------|
| **Schema validation** | Field types, required fields, allowed values | JSON Schema, Avro schema, Pydantic, Great Expectations | On extract (before processing) |
| **Null checks** | Required fields are not null | `WHERE required_col IS NULL` count = 0 | After load |
| **Range checks** | Numeric values within expected bounds | `WHERE amount < 0 OR amount > 1000000` | After load |
| **Uniqueness** | No duplicate records on key columns | `GROUP BY key HAVING COUNT(*) > 1` = 0 rows | After load |
| **Referential integrity** | Foreign keys exist in parent table | LEFT JOIN parent WHERE parent.id IS NULL = 0 rows | After load |
| **Freshness** | Data is recent enough | `MAX(updated_at)` within SLA threshold | After load |
| **Volume** | Record count is within expected range | Compare to historical average, flag if <50% or >200% | After load |
| **Distribution** | Values distributed as expected (no sudden skew) | Compare value distribution to baseline | After load, on schedule |
| **Cross-source consistency** | Totals match between source and target | `SUM(source.amount) = SUM(target.amount)` | After load |
| **Format validation** | Strings match expected patterns | Regex for emails, phone numbers, dates | On extract |

### Data quality decision: reject vs quarantine vs fix

| Strategy | When to Use | Implementation |
|----------|-------------|----------------|
| **Reject (fail the pipeline)** | Critical data, no tolerance for bad records | Validation gate, pipeline stops on failure |
| **Quarantine (route to error table)** | Most pipelines - process good records, investigate bad ones later | Error table with original record + error reason |
| **Auto-fix (coerce/default)** | Well-understood issues with safe defaults | NULL -> default value, trim whitespace, normalize case |
| **Flag (load but mark)** | Analytics where completeness matters more than perfection | Add `_quality_flag` column, filter in queries |

## Backfill Strategies

| Strategy | How It Works | Pros | Cons |
|----------|-------------|------|------|
| **Full reprocess** | Delete target, rerun from scratch | Simple, guaranteed clean | Slow, downtime, expensive |
| **Date-range batches** | Reprocess one date partition at a time | Manageable, verifiable per batch | Need partitioned target table |
| **Parallel shadow** | Run backfill pipeline alongside live pipeline | No downtime, can verify before swap | Double compute cost, merge complexity |
| **Incremental patch** | Update only changed/affected records | Fast, minimal disruption | Must identify affected records accurately |
| **Blue-green swap** | Build new table, swap when complete | Zero downtime, atomic cutover | Double storage during build |

### Backfill checklist

- [ ] Pipeline accepts arbitrary date range parameters (not just "today")
- [ ] Pipeline is idempotent (safe to rerun any date range)
- [ ] Target supports upsert or partition-level replace
- [ ] Live pipeline continues running during backfill
- [ ] Verification step compares backfilled data against expectations
- [ ] Backfilled records are distinguishable (optional metadata flag)
- [ ] Rate limiting prevents backfill from overwhelming source systems

## Common Failure Modes and Recovery

| Failure Mode | Detection | Recovery Pattern |
|-------------|-----------|-----------------|
| **Source unavailable** | Connection timeout, HTTP 5xx | Retry with exponential backoff, alert after N failures, skip run if non-critical |
| **Schema drift** | New/missing/renamed columns in source | Schema registry, validate before processing, alert on unknown columns |
| **Data volume spike** | Record count >>200% of baseline | Autoscale workers, chunk processing, alert for investigation |
| **Data volume drop** | Record count <<50% of baseline | Alert immediately (source may have broken), don't overwrite target with incomplete data |
| **Partial batch failure** | Some records fail mid-batch | Checkpoint after each successful chunk, resume from last checkpoint |
| **Target full/unavailable** | Write fails, disk full, connection refused | Retry with backoff, buffer locally, alert for manual intervention |
| **Duplicate delivery** | Same records arriving twice | Idempotent writes (upsert), dedup by unique key |
| **Late-arriving data** | Records arrive after batch window closed | Reprocess affected partition, or append-only with dedup |
| **Timezone/DST issues** | Records assigned to wrong date partition | Store and process in UTC, convert only for display |
| **Character encoding** | Garbled text, failed parsing | Detect encoding on extract, normalize to UTF-8 early |

## Idempotent Write Patterns by Database Type

| Database Type | Pattern | Implementation |
|---------------|---------|----------------|
| **PostgreSQL** | UPSERT | `INSERT ... ON CONFLICT (key) DO UPDATE SET ...` |
| **MySQL** | UPSERT | `INSERT ... ON DUPLICATE KEY UPDATE ...` |
| **SQL Server** | MERGE | `MERGE INTO target USING source ON ... WHEN MATCHED THEN UPDATE WHEN NOT MATCHED THEN INSERT` |
| **BigQuery** | MERGE or partition replace | `MERGE` statement or `DELETE partition + INSERT` |
| **Snowflake** | MERGE | `MERGE INTO target USING source ON ...` |
| **Redshift** | Delete + Insert | `DELETE FROM target WHERE key IN (source keys); INSERT ...` (no native MERGE) |
| **DynamoDB** | PutItem (overwrite) | `PutItem` with full item replaces by default on same key |
| **MongoDB** | Upsert | `updateOne({_id: key}, {$set: doc}, {upsert: true})` |
| **Elasticsearch** | Index by ID | `PUT /index/_doc/{id}` overwrites by default |
| **S3 / Data Lake** | Partition overwrite | Write entire partition (date=YYYY-MM-DD), overwrite previous files |

### Write pattern decision

```
Does the target support MERGE/UPSERT natively?
  YES --> Use MERGE/UPSERT on natural key
  NO  --> Is data partitioned (by date, region, etc.)?
    YES --> Delete + rewrite entire partition (idempotent at partition level)
    NO  --> Delete matching keys + insert (two-step within transaction)
```
