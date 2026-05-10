# Delta Tables on Fabric — V-Order, OPTIMIZE, VACUUM, Z-Order, Maintenance

## Why Delta on Fabric
Microsoft Fabric Lakehouse uses **Delta Lake as the default table format**. Benefits:
- Better performance (faster queries / processing).
- Reliability — ACID transactions, integrity checks.
- Flexibility — works for structured (tables) and semi-structured (JSON).
- Consistency — all Fabric tools (Power BI, notebooks, pipelines) speak Delta.
- No extra setup — Fabric applies Delta format automatically when you load.

The Spark engine used in Fabric shares foundations with Synapse Analytics Runtime for Apache
Spark, but applies different defaults/optimizations.

Supported formats in Fabric Lakehouse Spark:
- Delta Lake (preferred, auto-optimized).
- CSV, JSON, Parquet, AVRO, legacy Hive table formats.

Differences vs Azure Synapse Spark defaults:
| Spark config | Fabric value | Synapse value | Purpose |
|---|---|---|---|
| `spark.sql.sources.default` | `delta` | `parquet` | Default table format |
| `spark.sql.parquet.vorder.default` | `true` (older) — **`false` for new workspaces today** | N/A | V-Order writer |
| `spark.sql.parquet.vorder.dictionaryPageSize` | 2 GB | N/A | Dictionary page size for V-Order |
| `spark.databricks.delta.optimizeWrite.enabled` | `true` | unset (false) | Optimize Write |

> Note: V-Order is **disabled by default in newly created Fabric workspaces** (write-heavy DE
> workloads). Switch to read-heavy resource profiles (`readHeavyforSpark`, `ReadHeavy`) to
> enable V-Order automatically for read-focused performance.

## V-Order (write-time Parquet optimization)
- File-level rewrite that improves **read** performance across Fabric engines (Power BI Direct
  Lake, Spark, SQL).
- Reorganizes Parquet (row-group distribution, encoding, compression).
- **Tradeoff**: ~15% slower writes on average; reads can improve substantially. Up to ~50%
  additional compression.
- **Open-source compatible** — files remain valid Parquet; Z-Order remains compatible.
- **Scope**: file-level. Compatible with Delta operations (compaction, vacuum, time travel).

### V-Order control levels (most-to-least specific overrides)
| Layer | Spark config / property | Default |
|---|---|---|
| **Session** | `spark.sql.parquet.vorder.default` | `false` for new Fabric workspaces |
| **Table property** | `TBLPROPERTIES("delta.parquet.vorder.enabled")` | unset |
| **Write operation** | DataFrame writer option `parquet.vorder.enabled` | unset |

Session set wins over table property when set; write-level wins per operation.

> In Fabric runtime 1.3+, the legacy `spark.sql.parquet.vorder.enable` setting is **removed**.
> Migration: drop it from code; V-Order is applied during Delta `OPTIMIZE`.

### Check current session value
```sql
%%sql
SET spark.sql.parquet.vorder.default
```

### Disable session V-Order (write-heavy)
```sql
%%sql
SET spark.sql.parquet.vorder.default=FALSE
```

### Enable session V-Order
```sql
%%sql
SET spark.sql.parquet.vorder.default=TRUE
```
When enabled at session level, **all** Parquet writes use V-Order — including non-Delta
Parquet tables and Delta tables with `parquet.vorder.enabled=false` (session overrides).

### Table-level V-Order
```sql
%%sql
CREATE TABLE person (id INT, name STRING, age INT)
USING parquet
TBLPROPERTIES("delta.parquet.vorder.enabled" = "true");

ALTER TABLE person SET TBLPROPERTIES("delta.parquet.vorder.enabled" = "true");
ALTER TABLE person SET TBLPROPERTIES("delta.parquet.vorder.enabled" = "false");
ALTER TABLE person UNSET TBLPROPERTIES("delta.parquet.vorder.enabled");
```
Note: Setting/unsetting only affects **future** writes. Existing Parquet files keep their
ordering. Use `OPTIMIZE … VORDER` to rewrite existing data.

### Write-operation V-Order (PySpark)
Inheriting session config:
```python
df_source.write.format("delta").mode("append").saveAsTable("myschema.mytable")

DeltaTable.createOrReplace(spark) \
  .addColumn("id","INT") \
  .addColumn("firstName","STRING") \
  .addColumn("middleName","STRING") \
  .addColumn("lastName","STRING", comment="surname") \
  .addColumn("birthDate","TIMESTAMP") \
  .location("Files/people") \
  .execute()

# replaceWhere: V-Order applies only to files affected by the predicate
df_source.write.format("delta").mode("overwrite") \
  .option("replaceWhere","start_date >= '2025-01-01' AND end_date <= '2025-01-31'") \
  .saveAsTable("myschema.mytable")
```
Force V-Order even when session is unset/false:
```python
df_source.write.format("delta").mode("overwrite") \
  .option("replaceWhere", "...") \
  .option("parquet.vorder.enabled", "true") \
  .saveAsTable("myschema.mytable")
```

## Optimize Write (Fabric default)
- Reduces small-file count and increases individual file size during writes.
- Enabled by default in Fabric runtime via `spark.databricks.delta.optimizeWrite.enabled = true`.
- Target file size is configurable.
- Fights the classic "small file problem" produced by streaming/batch ingestion.

## Low Shuffle Merge (Fabric default)
- Open-source Delta `MERGE` over-shuffles unchanged rows. Fabric runtime adds a Low-Shuffle
  Merge optimization controlled by `spark.microsoft.delta.merge.lowShuffle.enabled` (default: ON).
- No code changes required; remains compatible with OSS Delta.

## Maintenance commands
Run via Spark (notebook or SJD) — **not** in SQL analytics endpoint or Warehouse SQL editor
(T-SQL only there).

### OPTIMIZE
- Bin-compaction: consolidates many small Parquet files into larger files.
- Force V-Order rewrite regardless of TBLPROPERTIES/session:
  ```sql
  %%sql
  OPTIMIZE <table|fileOrFolderPath> VORDER;
  OPTIMIZE <table|fileOrFolderPath> WHERE <predicate> VORDER;
  OPTIMIZE <table|fileOrFolderPath> WHERE <predicate>
  [ZORDER BY (col1, col2, …)] VORDER;
  ```
  Order in execution: bin compaction → ZORDER → VORDER.
- Inherit TBLPROPERTIES/session:
  ```sql
  OPTIMIZE <table|fileOrFolderPath>;
  OPTIMIZE <table|fileOrFolderPath> WHERE predicate;
  OPTIMIZE <table|fileOrFolderPath> WHERE predicate
  [ZORDER BY (col1, col2, …)];
  ```
- Syntax pitfall: in notebooks, **space required** between `%%sql` and `OPTIMIZE`. `%%sqlOPTIMIZE table_name;` is invalid.

### Z-Order vs V-Order
| Technique | What it does | When to use |
|---|---|---|
| `ZORDER BY (...)` | Co-locates related values to improve **data skipping** for filters | Queries repeatedly filter on known columns |
| `VORDER` | Optimizes Parquet layout for broad read efficiency | Read-heavy across engines |
| Combine | Z-Order then V-Order in single OPTIMIZE | Frequent filters + read-heavy |

### VACUUM
- Removes dereferenced Delta files older than retention threshold (default 7 days).
```sql
%%sql
VACUUM schema_name.table_name;
VACUUM schema_name.table_name RETAIN 168 HOURS;
```
- Shorter retention → less time travel; portal/API fails by default for `< 168 hours`. Override
  with `spark.databricks.delta.retentionDurationCheck.enabled=false` in the Environment Spark
  properties.

### Why maintenance is needed
- Skewed new data, many small files from batch/streaming ingestion, growth from updates/deletes
  (Parquet immutability), accumulation of older logs.

### Where to run
- Fabric notebooks (Spark runtime)
- Spark job definitions
- **Lakehouse Maintenance in Explorer** (portal — UI-driven, see file 03)

For **SQL endpoint workflows**, use the portal Maintenance UI or a notebook — endpoint itself
is T-SQL only and doesn't accept these commands.

## Anti-patterns / gotchas
- Running `VACUUM` with very short retention while concurrent writers/readers/time-travel needs
  exist → potential corruption / lost history.
- Forgetting that ALTER TABLE TBLPROPERTIES doesn't physically rewrite — must run `OPTIMIZE …
  VORDER` (or omit VORDER) to materialize.
- Using `%%sqlOPTIMIZE` instead of `%%sql\nOPTIMIZE` (parser error).
- Expecting `OPTIMIZE/VACUUM` to run in SQL analytics endpoint — it doesn't.
- Expecting V-Order benefit on write-heavy ingestion — it slows writes; disable V-Order or use
  default behavior on new Fabric workspaces.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-and-delta-tables
- https://learn.microsoft.com/en-us/fabric/data-engineering/delta-optimization-and-v-order
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-table-maintenance
