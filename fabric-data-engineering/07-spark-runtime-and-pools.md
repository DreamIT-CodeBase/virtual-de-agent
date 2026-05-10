# Fabric Spark — Runtimes, Pools, Compute, Capacity

## Fabric Runtime overview
"Microsoft Fabric Runtime" = Apache Spark + Delta Lake + Native Execution Engine + default
language packages, integrated with Fabric platform.

| Component | Runtime 1.2 (EOSA) | Runtime 1.3 (GA, default) | Runtime 2.0 (Public Preview) |
|---|---|---|---|
| Apache Spark | 3.4.1 | 3.5.5 | 4.0.0 |
| Delta Lake | 2.4.0 | 3.2 | 4.0.0 |
| Operating System | Mariner 2.0 | Mariner 2.0 | Mariner 3.0 |
| Java | 11 | 11 | 21 |
| Scala | 2.12.17 | 2.12.17 | 2.13.16 |
| Python | 3.10 | 3.11 | 3.12.11 |

> Recommendation: use the latest GA runtime in production (currently 1.3).

### Native Execution Engine (NEE)
- C++ vectorized execution path via **Apache Gluten + Velox**.
- Supports Parquet and Delta across Spark APIs in Runtime 1.3 (Spark 3.5) and Runtime 2.0
  (Spark 4.0).
- No code changes required; falls back to JVM Spark for unsupported operators.
- Toggle: `spark.native.enabled` per application.
- Reported gains: up to **6x** vs OSS Spark on TPC-DS @ SF1000 with Delta → ~83% compute-cost
  savings on a fixed Fabric cluster.
- Preserves Fabric Spark optimizations (AQE, cost-based rewrites, column pruning, predicate
  pushdown).
- **Fabric Spark Advisor** alerts in real time when execution falls back to JVM.

### Built-in optimizations (~100)
- Partition caching (FileSystem partition cache → fewer metastore calls).
- Cross Join → Projection of Scalar Subquery rewrite.
- Built-in **Intelligent Cache** (file-level cache layered into the runtime).
- Native writers with **V-Order on by default in older runtimes** (now off by default for new
  workspaces; enable per resource profile or session).

### Changing runtime
- **Workspace level**: Workspace Settings → Data Engineering/Science → Spark settings →
  Environment tab → Runtime version → Save. Existing sessions continue; next session uses new
  runtime.
- **Environment item level**: open env item → Runtime dropdown → Save → Publish. Attach env
  to notebook/SJD.

Migration consequences:
- Spark settings: incompatible settings issue warning and are not applied.
- Libraries: Python/R libs usually carry over if version unchanged; **JARs** likely need
  rebuild because of Scala/Java/Spark/OS changes. Conflicts logged at build time.

### Delta protocol upgrades
- Backwards compatible by default; forward compatibility can break after `delta.upgradeTableProtocol(minReader, minWriter)`.
- Upgrade is **non-reversible**; verify all consumers.
- Reader/writer protocols are tracked separately. See "How does Delta Lake manage feature compatibility?".

## Spark compute (pools)

### Starter pools
- Always-on, preconfigured **Medium-node** clusters → session typically **5–10 s** to start.
- Used by default unless workspace config overrides.
- Charges only for **active session time**, not idle pool time, not Spark context init.

Why startup may exceed 5–10 s:
| Reason | Impact |
|---|---|
| Custom libraries / Spark properties (Quick mode) | +30 s – 5 min |
| Custom libraries (Full mode) | +1 – 3 min |
| Full mode with **custom live pool** | ~5 s (snapshot preinstalled) |
| Region starter pool exhaustion | +2 – 5 min for new cluster |
| Tenant Private Links / Managed VNets | +2 – 5 min (starter pools not supported) |

### Custom Spark pools
- Workspace admins create them. Capacity admin must grant "workspace admins can size custom
  Spark pools" tenant setting.
- Free to create — billed only when sessions are active.
- Default custom pool startup: **~3 minutes** (cluster acquisition).
- Custom **live pool** with Full-mode env → ~5 s starts (cluster pre-hydrated).
- Default session expiration **20 min**; pool deallocates 2 min after last session expires.

### Nodes
- 1 head node + N worker nodes. Single-node mode possible (driver+executor on one halved node).
- Head runs Livy, YARN RM, ZooKeeper, Spark driver. Workers run Spark Executor service.
- **Node:executor ratio is always 1:1** in Fabric.

### Node sizes
| Size | vCore | Memory |
|---|---|---|
| Small | 4 | 32 GB |
| Medium | 8 | 64 GB |
| Large | 16 | 128 GB |
| X-Large | 32 | 256 GB |
| XX-Large | 64 | 512 GB |

> X-Large and XX-Large are not allowed on Fabric trial SKUs.

Node size changes after pool creation are allowed but require active session restart.

### Capacity ↔ Spark vCores
- **1 capacity unit = 2 Spark vCores** (base).
- **3× burst multiplier** applies to compute: total Spark vCores = `CU × 2 × 3`.
- Example: F64 → 64 CUs → **128 base** Spark vCores → with burst **384 Spark vCores**.

Possible custom pool configs at F64 (max nodes when fully sized):
| SKU | CUs | Max Spark vCores | Node size | Max nodes |
|---|---|---|---|---|
| F64 | 64 | 384 | Small | 96 |
| F64 | 64 | 384 | Medium | 48 |
| F64 | 64 | 384 | Large | 24 |
| F64 | 64 | 384 | X-Large | 12 |
| F64 | 64 | 384 | XX-Large | 6 |

### Autoscale
- Set min/max nodes; cluster auto-scales based on load.
- `spark.yarn.executor.decommission.enabled = true` by default → underutilized nodes shut down.
  Set to `false` to slow scale-down.
- Disable autoscale → fixed node count.

### Dynamic allocation (executors)
- Spark requests more executors as load grows; releases on idle/completion.
- Reservation at submit time uses `min nodes`; max-up to `max nodes`.

### Billing rules (Spark)
- Charged for **active session time only**.
- Not charged for: cluster acquisition, Spark context init, idle pools, library personalization
  if separate from execution.
- Billing stops when session stops or expires.

## Workspace admin settings (Spark)
- Workspace Settings → Data Engineering/Science → Spark settings:
  - Default runtime version (1.2 / 1.3 / 2.0).
  - Default pool (starter or any custom pool).
  - Default environment to attach to notebooks/SJDs (libraries + Spark properties).
  - High-concurrency session settings.
  - Notebook session timeout default.
- Tenant admin sets capacity-level Spark behavior (custom pool sizing, Private Link, etc.).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/spark-compute
- https://learn.microsoft.com/en-us/fabric/data-engineering/runtime

---

## Per-runtime detail pages (added)

### Runtime 1.2 — EOSA (deprecated 31 March 2026)
- Apache Spark **3.4.1** (maintenance over 3.4.0; resolved 2,600+ Jira tickets).
- OS Mariner 2.0 / Java 11 / Scala 2.12.17 / Python 3.10 / Delta Lake 2.4.0 / R 4.2.2.
- **End of Support announcement**: deprecated 31 March 2026 — upgrade to 1.3.
- Notable Spark-side features (R1.2 era):
  - **Concurrent Writes** via File Output Committer Algorithm — enabled by default
    via `spark.sql.enable.concurrentWrites = true`. Does **not** support parallel
    `INSERT OVERWRITE` with dynamic partition overwrite — use
    `spark.sql.sources.partitionOverwriteMode = dynamic` instead.
  - **Smart reads** that skip files from failed jobs: controlled by
    `spark.sql.auto.cleanup.enabled`. Files include a `tid-{jobID}` identifier;
    `_committed_{jobID}` marker replaces the historical `_success` marker.
  - New SQL: `CLEANUP ('/path/to/dir') [RETAIN number HOURS];` and
    `CLEANUP [db_name.]table_name [RETAIN number HOURS];` (default retention 7 days).
  - Optional flag `spark.sql.deleteUncommittedFilesWhileListing` (default false; can
    slow reads if enabled — prefer manual cleanup on idle clusters).
- Comes with full Anaconda bundle + commonly-used Java/Scala libs.

Source: https://learn.microsoft.com/en-us/fabric/data-engineering/runtime-1-2

### Runtime 1.3 — GA (default for new workspaces)
- Apache Spark **3.5** (3.5.0 is the sixth in the 3.x series; 1,300+ issues).
- OS Mariner 2.0 / Java 11 / Scala 2.12.17 / Python 3.11 / Delta Lake 3.2 / R 4.4.1.
- New Spark capabilities: SQL identifier clause, named SQL function arguments,
  HyperLogLog SQL aggregations, Python UDTFs, simplified DeepSpeed distributed
  training, structured-streaming watermark propagation, `dropDuplicatesWithinWatermark`.
- **Native Execution Engine** supported here. Toggle via env Spark compute →
  Acceleration → "Enable native execution engine".
- Delta Spark 3.2 — Maven artifact rename `delta-core` → `delta-spark`.
- **Deprecation note**: `EventHubConnector` is deprecated and will be removed in
  future Fabric Runtimes — use the **Kafka Spark Connector** (Event Hubs is Kafka
  protocol-compatible).

Source: https://learn.microsoft.com/en-us/fabric/data-engineering/runtime-1-3

### Runtime 2.0 — Public Preview
- Apache Spark **4.0.0**, OS **Azure Linux 3.0 / Mariner 3.0**, Java **21**,
  Scala **2.13**, Python **3.12**, Delta Lake **4.0**, R **4.5.2**.
- Full Spark 4.0 highlights: VARIANT type, SQL UDFs, session variables, pipe
  syntax, string collation, native plotting API for PySpark, Python Data Source
  API, Python UDTFs, unified profiling, Arbitrary State API v2 + State Data Source
  for streaming.
- **SparkR is deprecated** in Spark 4.0 and may be removed in a future version.
- **WASB protocol on GPv2 Azure Storage is deprecated** — use ABFS instead.
- Performance:
  - **Native Execution Engine** with **vectorized CSV parser**.
  - Parallel **Delta snapshot loading** (NEE feature) reduces query startup time.
  - Up to ~6× perf vs OSS Spark on TPC-DS.
- Delta Lake 4.0 specifics:
  - **Z-ordering** and **Liquid Clustering** for layout/optimization.
  - "Delta 4.0-specific features are experimental and only work in Spark experiences"
    (notebooks, SJDs). Don't enable if the table is shared across other Fabric
    workloads — protocol mismatch risk.
- Compute management (R2.0): **Resource profiles** (predefined allocations) and
  **Custom Live Pools (preview)** for pre-warmed pools that drastically reduce
  cold-start; initial R2.0 sessions may take a few minutes to start otherwise.
- VS Code Fabric Spark extension supports R2.0 for notebooks and SJDs.

Source: https://learn.microsoft.com/en-us/fabric/data-engineering/runtime-2-0
