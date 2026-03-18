# Alerting Patterns Reference

Quick-reference tables and decision trees for monitoring, alerting, and SLO design.

## Golden Signals by Service Type

### API / Web Service

| Signal | What to Measure | Metric Example | Alert Threshold |
|--------|----------------|----------------|-----------------|
| Latency | Request duration (p50, p95, p99) | `http_request_duration_seconds` | p95 > SLO for 5 min |
| Traffic | Requests per second | `http_requests_total` rate | Sudden drop > 50% |
| Errors | 5xx rate, error ratio | `http_requests_total{status=~"5.."}` | Error rate > 1% for 5 min |
| Saturation | Connection pool, thread pool, CPU | `process_open_fds` / limit | > 80% capacity |

### Background Worker / Queue Consumer

| Signal | What to Measure | Metric Example | Alert Threshold |
|--------|----------------|----------------|-----------------|
| Latency | Job processing time | `job_duration_seconds` | p95 > expected duration 2x |
| Traffic | Jobs processed per second | `jobs_processed_total` rate | Drop to 0 for > 5 min |
| Errors | Failed jobs, DLQ depth | `jobs_failed_total` | Failure rate > 5% |
| Saturation | Queue depth, worker utilization | `queue_depth` | Growing for > 15 min |

### Database

| Signal | What to Measure | Metric Example | Alert Threshold |
|--------|----------------|----------------|-----------------|
| Latency | Query duration (p95, p99) | `pg_stat_activity` duration | p95 > 100ms |
| Traffic | Queries per second, connections | `pg_stat_database_tup_fetched` | Sudden spike > 3x normal |
| Errors | Failed queries, deadlocks | `pg_stat_database_deadlocks` | Any deadlock |
| Saturation | Connection pool %, disk IOPS, replication lag | `pg_stat_activity` count / max | > 80% connections |

### Cache (Redis / Memcached)

| Signal | What to Measure | Metric Example | Alert Threshold |
|--------|----------------|----------------|-----------------|
| Latency | Command duration | `redis_commands_duration_seconds` | p99 > 5ms |
| Traffic | Commands per second, hit ratio | `redis_keyspace_hits / (hits + misses)` | Hit ratio < 80% |
| Errors | Rejected connections, OOM errors | `redis_rejected_connections` | Any rejection |
| Saturation | Memory usage vs maxmemory, evictions | `redis_memory_used / redis_memory_max` | > 90% memory |

## Alert Severity Levels

| Severity | Response Time | Notification | Example | Action |
|----------|--------------|-------------|---------|--------|
| **P1 - Critical** | < 15 min | Page (phone call) | Service down, data loss risk | Drop everything, all hands |
| **P2 - High** | < 1 hour | Page (push notification) | Degraded performance, partial outage | Immediate investigation |
| **P3 - Medium** | < 4 hours | Slack/chat notification | Non-critical errors elevated, capacity warning | Investigate during business hours |
| **P4 - Low** | Next business day | Email/ticket | Disk approaching 80%, cert expiring in 30d | Schedule fix |
| **P5 - Info** | No response needed | Dashboard/log only | Deploy completed, config changed | Informational only |

### Severity Decision Tree

```
Are users unable to complete their primary task?
  YES → Is it all users or a subset?
         ALL users   → P1 - Critical
         Subset      → P2 - High
  NO  →
    Is there measurable degradation users might notice?
      YES → P3 - Medium
      NO  →
        Will this become user-facing if not addressed?
          YES, within hours → P3 - Medium
          YES, within days  → P4 - Low
          NO / unlikely     → P5 - Info
```

## Alert Fatigue Prevention Checklist

- [ ] Every alert has a runbook with clear remediation steps
- [ ] Every alert requires human action (if not, delete it or make it a dashboard)
- [ ] No duplicate alerts for the same symptom (consolidate overlapping alerts)
- [ ] Alerts fire on symptoms (user impact), not causes (CPU usage)
- [ ] Alert thresholds tuned to avoid firing during normal variance
- [ ] Flapping alerts have hysteresis (must sustain for N minutes before firing)
- [ ] Monthly alert review: delete or tune any alert that fired > 5x without action
- [ ] On-call receives fewer than 2 pages per shift outside business hours
- [ ] Alerts include context: what's broken, likely cause, link to dashboard and runbook
- [ ] Grouping/deduplication configured (one incident, one page, not 50 alerts)

## SLO/SLI Templates

### API Service

```
SLI: Availability
  Good events:  HTTP requests with status < 500
  Total events: All HTTP requests
  Measurement:  (non-5xx requests / total requests) * 100

SLI: Latency
  Good events:  HTTP requests completing in < 500ms
  Total events: All HTTP requests
  Measurement:  (fast requests / total requests) * 100

SLO Target: 99.9% availability, 99.5% latency
Window: 30 days rolling
Error budget: 0.1% = ~43 min downtime/month
```

### Background Worker

```
SLI: Processing success rate
  Good events:  Jobs completed successfully
  Total events: All jobs attempted
  Measurement:  (successful jobs / total jobs) * 100

SLI: Freshness
  Good events:  Jobs completed within expected time
  Total events: All jobs enqueued
  Measurement:  (on-time jobs / total jobs) * 100

SLO Target: 99.5% success, 95% freshness (< 5 min processing)
Window: 30 days rolling
Error budget: 0.5% = ~3.6 hours of failures/month
```

### Database

```
SLI: Query success rate
  Good events:  Queries returning without error
  Total events: All queries executed

SLI: Query latency
  Good events:  Queries completing in < 100ms
  Total events: All queries executed

SLO Target: 99.99% success, 99% latency
Window: 30 days rolling
```

### Cache

```
SLI: Hit rate
  Good events:  Cache hits
  Total events: All cache lookups

SLI: Latency
  Good events:  Lookups completing in < 5ms
  Total events: All cache lookups

SLO Target: 95% hit rate, 99.9% latency
Window: 7 days rolling
```

### Error Budget Burn Rate Alerts

| Burn Rate | Meaning | Alert Window | Severity | Response |
|-----------|---------|-------------|----------|----------|
| 14.4x | Budget exhausted in 2 hours | 5 min sustained | P1 - Page | Immediate |
| 6x | Budget exhausted in 5 hours | 30 min sustained | P2 - Page | Urgent |
| 3x | Budget exhausted in 10 hours | 2 hour sustained | P3 - Ticket | Business hours |
| 1x | Budget on track to exhaust | 6 hour sustained | P4 - Info | Monitor |

## Dashboard Layout Patterns

### Overview Dashboard (All Services)

```
Row 1: Service health grid (green/yellow/red per service)
Row 2: Global error rate | Global request rate | Active incidents
Row 3: Top 5 error-producing endpoints | Recent deploys timeline
```

### Service Dashboard (Single Service)

```
Row 1: Request rate | Error rate | Latency p50/p95/p99
Row 2: SLO status + error budget remaining
Row 3: Saturation (CPU, memory, connections, queue depth)
Row 4: Dependency health (database, cache, downstream services)
Row 5: Recent deploys overlay on all graphs
```

### Debugging Dashboard (Investigation)

```
Row 1: Error breakdown by type/endpoint/status code
Row 2: Latency breakdown by endpoint + percentile heatmap
Row 3: Request/response size distribution
Row 4: Individual slow/failed request traces (link to tracing)
Row 5: Resource usage detail (GC pauses, thread pool, FD count)
Row 6: Downstream dependency latency breakdown
```

### Dashboard Design Rules

| Rule | Why |
|------|-----|
| Default time range: 6 hours | Most investigations start here |
| Deploy markers on every graph | Most issues correlate with deploys |
| Use rate() not raw counters | Counters only go up - rate shows change |
| Include "last week" overlay | Shows what's normal vs abnormal |
| Red/yellow/green thresholds | Glanceable health at a glance |
| Link from alert to dashboard | One click from page to context |

## PromQL / Metrics Query Patterns

### Request Rate

```promql
# Requests per second
rate(http_requests_total[5m])

# By status code
sum by (status_code) (rate(http_requests_total[5m]))

# Error ratio
sum(rate(http_requests_total{status_code=~"5.."}[5m]))
/ sum(rate(http_requests_total[5m]))
```

### Latency

```promql
# p95 latency
histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket[5m])))

# p99 latency per endpoint
histogram_quantile(0.99, sum by (le, endpoint) (rate(http_request_duration_seconds_bucket[5m])))

# Average latency (less useful but sometimes needed)
rate(http_request_duration_seconds_sum[5m])
/ rate(http_request_duration_seconds_count[5m])
```

### Saturation

```promql
# CPU usage
rate(process_cpu_seconds_total[5m])

# Memory usage ratio
process_resident_memory_bytes / process_virtual_memory_bytes

# Connection pool usage
db_connections_active / db_connections_max

# Queue depth trend (is it growing?)
deriv(queue_depth[15m]) > 0
```

### SLO Burn Rate

```promql
# Error burn rate (14.4x = page-worthy)
(
  sum(rate(http_requests_total{status_code=~"5.."}[5m]))
  / sum(rate(http_requests_total[5m]))
) / (1 - 0.999)  # 0.999 = SLO target

# Multi-window burn rate (short + long must both fire)
# Short window (5m) catches spikes
# Long window (1h) prevents flapping
```

### Useful Patterns

| Pattern | PromQL | Use |
|---------|--------|-----|
| Rate of change | `rate(metric[5m])` | Requests/sec, errors/sec |
| Percentage | `metric_a / metric_b * 100` | Error rate, cache hit rate |
| Top N | `topk(5, metric)` | Busiest endpoints, worst latency |
| Trend | `deriv(metric[15m])` | Is this growing or shrinking? |
| Anomaly | `metric > avg_over_time(metric[7d]) * 2` | Significantly above normal |
| Absent | `absent(metric)` | Alert if metric stops reporting |

## On-Call Escalation Decision Tree

```
Alert fires
  │
  ├─ Can you understand the alert and its runbook?
  │    NO  → Escalate to alert owner immediately
  │    YES ↓
  │
  ├─ Does the runbook resolve the issue?
  │    YES → Follow runbook, resolve, document any deviations
  │    NO  ↓
  │
  ├─ Can you diagnose and fix within 15 minutes?
  │    YES → Fix it, update the runbook with what you learned
  │    NO  ↓
  │
  ├─ Is this P1 (service down, all users impacted)?
  │    YES → Page the service owner + engineering lead
  │          Start incident channel
  │          Post status page update
  │    NO  ↓
  │
  ├─ Is this P2 (degraded, subset impacted)?
  │    YES → Page the service owner
  │          Investigate while waiting for response
  │    NO  ↓
  │
  └─ P3/P4 → Create a ticket, investigate during business hours
              Silence the alert if it will keep firing
```

### Escalation Contact Matrix

| Service Area | Primary | Secondary | Escalation |
|-------------|---------|-----------|------------|
| API / Web | On-call engineer | Service team lead | Engineering manager |
| Database | DBA on-call | Platform team | VP Engineering |
| Infrastructure | Platform on-call | Platform lead | Engineering manager |
| Security incident | Security on-call | CISO | CTO |

### Incident Communication Template

```
INCIDENT: [short description]
SEVERITY: P1/P2/P3
IMPACT: [what users experience]
STATUS: Investigating / Identified / Mitigating / Resolved
TIMELINE:
  HH:MM - Alert fired
  HH:MM - Engineer engaged
  HH:MM - Root cause identified
  HH:MM - Mitigation applied
NEXT UPDATE: [time]
```
