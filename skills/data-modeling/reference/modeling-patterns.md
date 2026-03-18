# Modeling Patterns Reference

Quick-reference tables for schema design decisions, relationship patterns, and data modeling approaches.

## Normalization Levels

| Level | Rule | Example Violation | When to Stop Here |
|-------|------|-------------------|-------------------|
| **1NF** | Atomic values, no repeating groups | `tags: "a,b,c"` in one column | Almost never - this is the bare minimum |
| **2NF** | 1NF + no partial dependencies on composite key | Non-key field depends on part of a composite PK | Rarely - partial dependencies cause update anomalies |
| **3NF** | 2NF + no transitive dependencies | `zip_code -> city` stored alongside other fields | Most OLTP systems. This is the default target |
| **BCNF** | Every determinant is a candidate key | Overlapping candidate keys with dependencies | When 3NF still has update anomalies (rare) |
| **4NF** | No multi-valued dependencies | Independent many-to-many relationships stored in one table | Only when you have independent multi-valued facts about an entity |
| **5NF** | No join dependencies | Table can be decomposed into smaller tables without loss | Academic. Almost never needed in practice |

### Normalization decision guide

```
Start at 3NF (default for transactional systems)
  |
  Need read performance on analytical queries?
    YES --> Denormalize selectively (materialized views, read replicas)
    NO  --> Stay at 3NF
  |
  Write-heavy with complex update patterns?
    YES --> Higher normalization reduces update anomalies
    NO  --> 3NF is fine
  |
  Data warehouse / analytics?
    YES --> Star/snowflake schema (intentionally denormalized)
```

## Relationship Implementation Patterns

### One-to-One (1:1)

| Approach | Implementation | When to Use |
|----------|---------------|-------------|
| **Same table** | All fields in one table | Fields always accessed together, no optional segment |
| **FK on either side** | Separate table with FK + unique constraint | Optional data (profile exists only for some users) |
| **Shared PK** | Child table PK = parent table PK | Tight coupling, always 1:1, never optional |

### One-to-Many (1:N)

| Approach | Implementation | When to Use |
|----------|---------------|-------------|
| **FK on child** | `orders.user_id` references `users.id` | Standard relational pattern (default choice) |
| **JSON array on parent** | `user.order_ids: [1,2,3]` | Document DBs, denormalized reads, small N |
| **Embedded subdocument** | `user.addresses: [{...}, {...}]` | Document DBs, data always accessed with parent |

### Many-to-Many (M:N)

| Approach | Implementation | When to Use |
|----------|---------------|-------------|
| **Junction table** | `enrollments(student_id, course_id)` | Default relational approach |
| **Junction with attributes** | `enrollments(student_id, course_id, grade, enrolled_at)` | When the relationship itself has data |
| **Array of IDs** | `student.course_ids: [1,2,3]` | Document DBs, small cardinality, read-heavy |
| **Materialized graph** | Adjacency list or nested sets | Hierarchical or graph-like M:N relationships |

## Soft Delete vs Hard Delete

| Dimension | Soft Delete | Hard Delete |
|-----------|------------|-------------|
| **Implementation** | `deleted_at` timestamp or `is_deleted` flag | `DELETE FROM table WHERE id = X` |
| **Recovery** | Easy (clear the flag) | Requires backup restoration |
| **Query complexity** | Every query needs `WHERE deleted_at IS NULL` | No extra conditions |
| **Storage** | Grows forever (deleted rows remain) | Reclaimed on delete |
| **Referential integrity** | FKs still valid (row exists) | Must handle cascades or set null |
| **Compliance (GDPR)** | May not satisfy "right to erasure" | Satisfies deletion requirements |
| **Audit trail** | Built-in (deleted_at timestamp) | Need separate audit log |
| **Index performance** | Partial index on `WHERE deleted_at IS NULL` helps | No overhead |

### When to use which

| Situation | Choice | Why |
|-----------|--------|-----|
| User-facing content (posts, comments) | Soft delete | Users expect "undo", support/admin may need to restore |
| Financial records | Soft delete (or neither - never delete) | Audit trail required, regulatory compliance |
| Session/token data | Hard delete | No business value in keeping, reduces storage |
| GDPR-regulated PII | Hard delete (or crypto-shred) | Legal requirement to actually remove data |
| Junction table rows | Hard delete | Relationship no longer exists, no need to preserve |
| Log/event data | TTL-based hard delete | Retention policy, storage management |

## Audit Trail Patterns

| Pattern | How It Works | Pros | Cons |
|---------|-------------|------|------|
| **Trigger-based** | DB triggers write to audit table on INSERT/UPDATE/DELETE | Automatic, can't bypass from app | DB-specific, performance overhead, hard to test |
| **Application-level** | App writes audit record alongside business write | Full control, includes context (who, why) | Can be bypassed, must remember to add everywhere |
| **Event sourcing** | Store events as source of truth, derive current state | Complete history, replay capability | High complexity, eventual consistency, storage growth |
| **CDC (Change Data Capture)** | Capture DB changelog (binlog/WAL) and stream to audit store | Non-invasive, captures all changes including direct DB edits | Infrastructure complexity, no application context (no "who/why") |
| **Temporal tables** | DB-native versioning (SQL:2011) | Automatic, query historical state with `AS OF` | Limited DB support (SQL Server, PostgreSQL, MariaDB) |

### Audit table structure

```
audit_log:
  id            -- PK
  table_name    -- which table changed
  record_id     -- PK of changed record
  action        -- INSERT, UPDATE, DELETE
  old_values    -- JSON of previous values (NULL for INSERT)
  new_values    -- JSON of new values (NULL for DELETE)
  changed_by    -- user/service that made the change
  changed_at    -- timestamp
  context       -- optional: request ID, reason, ticket number
```

## ID Type Comparison

| Type | Format | Size | Sortable | Globally Unique | URL-Safe | Predictable |
|------|--------|------|----------|-----------------|----------|-------------|
| **Auto-increment** | `1, 2, 3, ...` | 4-8 bytes | Yes (by creation) | No (per-table only) | Yes | Yes (security risk for enumeration) |
| **UUID v4** | `550e8400-e29b-41d4-a716-446655440000` | 16 bytes | No (random) | Yes | Needs encoding | No |
| **UUID v7** | `018e7b3e-5c6a-7xxx-xxxx-xxxxxxxxxxxx` | 16 bytes | Yes (time-prefixed) | Yes | Needs encoding | Partially (timestamp visible) |
| **ULID** | `01ARZ3NDEKTSV4RRFFQ69G5FAV` | 16 bytes | Yes (time-prefixed) | Yes | Yes (Crockford base32) | Partially (timestamp visible) |
| **Snowflake ID** | `6820689571104768` | 8 bytes | Yes (time-prefixed) | Yes (with machine ID) | Yes | Partially |
| **NanoID** | `V1StGXR8_Z5jdHi6B-myT` | Configurable | No | Yes (probabilistic) | Yes | No |
| **Prefixed ID** | `usr_abc123`, `ord_xyz789` | Varies | Depends on suffix | Depends on suffix | Yes | No |

### ID selection guide

```
Single database, internal only?
  YES --> Auto-increment (simplest)
  NO  --> Need time-sortable? (good for B-tree indexes, range queries)
    YES --> UUID v7 or ULID
    NO  --> UUID v4
  |
  User-facing API?
    YES --> Prefixed IDs (usr_xxx, ord_xxx) for debuggability
    NO  --> Raw UUID/ULID fine
  |
  Need to prevent enumeration?
    YES --> Never use auto-increment for external IDs
```

## Polymorphic Association Approaches

| Approach | Also Known As | Implementation | Pros | Cons |
|----------|--------------|----------------|------|------|
| **STI** (Single Table Inheritance) | One table, type column | All subtypes in one table with `type` discriminator, nullable columns for type-specific fields | Simple queries, no JOINs | Sparse nulls, wide table, shared constraints |
| **MTI** (Multi-Table Inheritance) | Concrete table per type | Separate table per subtype, each has full set of columns | Clean per-type schema, type-specific constraints | Querying across types requires UNION, duplicated common columns |
| **CTI** (Class Table Inheritance) | Shared base + type tables | Base table with common fields, separate tables per type for specific fields, joined by PK | No nulls, clean schema, shared + specific fields | JOINs required for full record, insert touches multiple tables |
| **Polymorphic FK** | Type + ID columns | `commentable_type` + `commentable_id` columns | Flexible, no extra tables | No FK constraint possible, type as string |
| **Exclusive belongs-to** | Multiple nullable FKs | `post_id`, `photo_id`, `video_id` - only one non-null | Real FK constraints, DB-enforced integrity | Grows with each type, CHECK constraint needed |

### Polymorphic approach decision

| Situation | Best Approach |
|-----------|--------------|
| Few subtypes, mostly same fields | STI |
| Many subtypes, rarely queried together | MTI |
| Shared behavior + type-specific fields, queried together | CTI |
| Arbitrary "belongs to many types" (comments on anything) | Polymorphic FK or exclusive belongs-to |
| Strict referential integrity required | Exclusive belongs-to or CTI |

## Temporal Data Patterns (Slowly Changing Dimensions)

| Type | Name | How It Works | History Preserved | Complexity |
|------|------|-------------|-------------------|------------|
| **SCD Type 0** | Fixed | Never update, keep original value | No changes allowed | Lowest |
| **SCD Type 1** | Overwrite | Update in place, no history | No | Low |
| **SCD Type 2** | Add row | New row with version/date range, old row marked inactive | Full history | Medium-high |
| **SCD Type 3** | Add column | Previous value stored in `_previous` column | One version back only | Low-medium |
| **SCD Type 4** | History table | Current in main table, history in separate table | Full history (separate) | Medium |
| **SCD Type 6** | Hybrid (1+2+3) | Combines current, history rows, and previous-value columns | Full history + quick access to previous | High |

### SCD Type 2 implementation

```
customers:
  id              -- surrogate key (auto-increment)
  customer_key    -- business/natural key (stable across versions)
  name            -- current or historical value
  email           -- current or historical value
  valid_from      -- when this version became active
  valid_to        -- when this version was superseded (NULL = current)
  is_current      -- boolean flag for easy filtering

Query current:  WHERE is_current = true
Query as-of:    WHERE valid_from <= @date AND (valid_to > @date OR valid_to IS NULL)
```

### Temporal pattern decision

| Situation | Choice | Why |
|-----------|--------|-----|
| Don't care about history | Type 1 (overwrite) | Simplest, no storage growth |
| Need full audit/history | Type 2 (add row) or Type 4 (history table) | Complete timeline of changes |
| Only care about "what was it before?" | Type 3 (add column) | Simple, no extra rows |
| History queries are rare but required | Type 4 (history table) | Keeps main table clean/fast |
| Data warehouse dimension table | Type 2 (standard approach) | Industry standard for dimensional modeling |
