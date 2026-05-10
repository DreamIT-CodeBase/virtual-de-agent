# Spark Performance Features — High Concurrency, Autotune, Intelligent Cache, Native Engine

## High Concurrency (HC) mode
Lets compatible Spark workloads **share one running session** instead of starting one per
workload. Each workload gets its own **REPL core** for state isolation.

### Key capabilities
- **Security**: sharing stays inside a single user boundary.
- **Multitasking**: switch notebooks instantly.
- **Cost efficiency**: better executor utilization, billing concentration.

### Speed
- Custom pools with HC: session start can be **up to 36× faster** than standard Spark.

### Sharing requirements (all must match)
- Same user boundary.
- Same **default lakehouse** configuration.
- Same **Spark compute settings**.

If any differ → Fabric starts a new session.

### Scheduling and isolation
- Executors allocated using **FAIR scheduling** across REPL cores → reduces starvation.
- New workloads create new REPL cores within the shared session.

### Billing behavior
- **Only the initiating notebook/activity is billed** for the shared Spark application.
- Subsequent sharers (Notebook 2..N) → no separate billing.
- Capacity Metrics also reports usage to the initiating item.
- Same rule applies to pipeline activities.

### Dynamic session-sharing limit
- **Default**: 5 notebooks per HC session.
- Configurable up to **50** via Environment Spark property:
  ```
  spark.highConcurrency.max = <2..50>
  ```
- Set on the Environment attached to the notebook/pipeline; Save + Publish; all attached
  consumers inherit.

When to increase limit:
| Scenario | Action |
|---|---|
| Large parallel pipelines (many notebook activities) | Increase to reduce session fragmentation |
| Peak interactive load | Increase for faster session acquisition |
| Cost-sensitive dense packing | Increase to match concurrency goals |
| Strict isolation required | Keep default 5 or lower |

### HC restrictions in features
- `%pip install` is **NOT supported** in HC mode.
- Notebook reference runs do not support inline lib installs in referenced notebooks.
- Reading/writing with **relative paths is non-functional in HC sessions**.
- Livy API also has HC support (independent acquisition; non-idempotent).

## Autotune (preview)
Automatic tuning of three Spark settings per query using ML on history.

| Setting | Default | What it controls |
|---|---|---|
| `spark.sql.shuffle.partitions` | 200 | Shuffle partition count for joins/aggregations |
| `spark.sql.autoBroadcastJoinThreshold` | 10 MB | Max table size to broadcast for joins |
| `spark.sql.files.maxPartitionBytes` | 128 MB | Max bytes per partition for Parquet/JSON/ORC reads |

### Status & defaults
- **Off by default**.
- **Only Runtime 1.2** is supported (NOT 1.3+ at the time of this doc).
- **Doesn't run** when High Concurrency mode is enabled or when **Private Endpoint** is enabled.
- Compatible with autoscaling.

### Best for
- Repetitive queries.
- Long-running queries (>15 s).
- **Spark SQL API** queries (NOT RDD).

### Enable
At environment level (recommended for shared workloads):
- Set Spark property `spark.ms.autotune.enabled = true` in the env.

Per session:
```sql
%%sql
SET spark.ms.autotune.enabled=TRUE
```
```python
spark.conf.set("spark.ms.autotune.enabled", "true")
```

Disable per session:
```sql
%%sql
SET spark.ms.autotune.enabled=FALSE
```

### How it works
Iterative loop:
1. Start at default settings.
2. Generate candidate configs around a baseline (centroid).
3. Predict best candidate via per-query ML model.
4. Apply config + run query.
5. Feed back results.

Typically converges in **20–25 iterations**. Built-in regression detection skips tuning for
queries with unusually large data volumes.

### Diagnostics — driver log entries `[Autotune]`
| Status | Meaning |
|---|---|
| `AUTOTUNE_DISABLED` | Skipped — autotune off |
| `QUERY_TUNING_DISABLED` | Skipped — query tuning off |
| `QUERY_PATTERN_NOT_MATCH` | Skipped — unsupported query type |
| `QUERY_DURATION_TOO_SHORT` | <15 s, not effective |
| `QUERY_TUNING_SUCCEED` | Tuning applied |

## Intelligent Cache
SSD-based per-node cache for files read from **OneLake / ADLS Gen2 (via shortcuts)**.

### Behavior
- Caches each read in local SSD on the Spark node.
- Auto-detects underlying file changes (compares tags) and refreshes stale entries.
- Evicts least-recently-used file when full.
- One cache per node, shared by all executors on that node.
- Multi-query sharing across queries that hit the same files.

### Defaults & state
- **Enabled by default** in Runtime 1.1 and 1.2 for all Spark pools / workspaces.
- Default cache size = **50%** of node storage.
- Performance gain: up to **60% faster** subsequent reads for cached files.

### Best for
- Repeated reads of same files; file size fits in cache.
- Delta Lake / Parquet / CSV.

### Not helpful when
- Files exceed cache size (eviction churn).
- Workloads with heavy shuffle (cache competes for storage).

### Toggle
```python
spark.conf.set("spark.synapse.vegas.useCache", "true")   # enable
spark.conf.set("spark.synapse.vegas.useCache", "false")  # disable
```
Can also be set at workspace or environment level.

## Native Execution Engine (recap)
- See file 07; toggled via `spark.native.enabled`.
- Up to ~6× faster on TPC-DS @ SF1000 with Delta; ~83% compute-cost saving.
- Falls back to JVM Spark for unsupported operators; Spark Advisor surfaces alerts.

## Library management — best-practice quick recap

| Need | Approach |
|---|---|
| Workspace-wide defaults | Admin sets default environment with libs |
| Per-project shared libs | Environment item attached to notebook/SJD |
| One-off interactive libs | Inline `%pip install` / `%conda install` in cell |
| R public libs | Inline `install.packages()` (no env support for CRAN currently) |
| JAR | Custom env library OR `%%configure {"conf":{"spark.jars":"abfss://…/lib.jar"}}` |

| Library type | Env mgmt | Inline |
|---|---|---|
| Python public (PyPI/Conda) | Yes | Yes |
| Python custom (.whl) | Yes | Yes |
| R public (CRAN) | No | Yes |
| R custom (.tar.gz) | Yes (custom) | Yes |
| Jar | Yes (custom) | Yes |

Inline rules:
- `%pip` over `!pip` — `%pip` distributes to driver and executors and handles conflicts.
- Python interpreter restarts on inline lib changes → put commands at top of notebook;
  variables before that point are lost.
- `%pip install` is **disabled in pipeline runs by default** — enable per activity by setting
  `_inlineInstallationEnabled = true` parameter (but it's not recommended for production
  pipelines because dependency trees can vary run-to-run).
- `%pip install` not supported in **HC mode**.
- `%pip install` not supported in **notebook reference runs** (remove from referenced notebooks).
- `%conda install` is slower but more reliable (resolves conflicts).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/high-concurrency-overview
- https://learn.microsoft.com/en-us/fabric/data-engineering/autotune
- https://learn.microsoft.com/en-us/fabric/data-engineering/intelligent-cache
- https://learn.microsoft.com/en-us/fabric/data-engineering/library-management

---

## High Concurrency (notebook configuration page — additional detail)

- **Default**: HC mode is **enabled by default** for all Fabric workspaces.
- Configure: Workspace settings → Data Engineering/Science → Spark settings → **High concurrency**:
  - Toggle **For notebooks** ON/OFF (also configurable for pipelines).
  - When OFF: section to configure inactivity period and the option to start a new HC session
    from the notebook menu are hidden.
- Start an HC session from a notebook: Run tab → session-type dropdown (default `Standard`) →
  **New high concurrency session**.
- Up to 5 notebooks can be attached by default (configurable to 50 via
  `spark.highConcurrency.max`).
- After the first HC session is running, opening a second notebook → Run tab → dropdown lists
  the existing HC session for attachment.
- Detach a notebook anytime to switch to a Standard session if it needs more dedicated compute.
- Session ID visible in the status bar — clicking it opens the monitoring detail page where
  jobs and logs are listed.

### HC monitoring & log separation
- HC mode emits **separated logs per notebook** so you can trace which notebook produced each
  Spark event.
- All Runs (Run menu) → list of historic + active sessions.
- Monitoring detail view: a **Related notebook** tab identifies which notebook ran which job
  inside the shared HC session.

### Pipelines + HC
- HC mode also applies to notebook activities inside pipelines. Use **session tags** to group
  shared sessions across pipeline activities (see config-high-concurrency-session-pipelines —
  page returned no content during the most recent crawl, see 00-index Unreachable section).

## Source URLs (added)
- https://learn.microsoft.com/en-us/fabric/data-engineering/configure-high-concurrency-session-notebooks
