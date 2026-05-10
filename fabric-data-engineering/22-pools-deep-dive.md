# Spark Pools Deep Dive — Starter, Custom, Native Engine

## Starter pools
Pre-warmed Medium-node pools that give "instant" Spark sessions without full cluster
provisioning per run.

### Defaults
- **Node size**: Medium (always).
- **Autoscale**: Enabled.
- **Dynamic executor allocation**: Enabled.
- Customizable in **Workspace settings → Data Engineering/Science → Spark settings → StarterPool**.
- **Admin role required** to customize.

### Default & maximum nodes by SKU
| SKU | CUs | Spark vCores | Default max nodes | Hard max nodes |
|---|---|---|---|---|
| F2 | 2 | 4 | 1 | 1 |
| F4 | 4 | 8 | 1 | 1 |
| F8 | 8 | 16 | 2 | 2 |
| F16 | 16 | 32 | 3 | 4 |
| F32 | 32 | 64 | 8 | 8 |
| F64 | 64 | 128 | 10 | 16 |
| Trial (≈F64) | 64 | 128 | 10 | 16 |
| F128 | 128 | 256 | 10 | 32 |
| F256 | 256 | 512 | 10 | 64 |
| F512 | 512 | 1024 | 10 | 128 |
| F1024 | 1024 | 2048 | 10 | 200 |
| F2048 | 2048 | 4096 | 10 | 200 |

## Custom pools
For workload-specific tuning. Required when starter pool sizing doesn't match needs.

### Prerequisites
- **Workspace Admin** to create.
- Capacity admin must enable **"Customized workspace pools"** in capacity Spark Compute settings.

### Startup time
- **Live pool + Full-mode environment**: ~5 seconds.
- **Without live pool config**: ~3 minutes.
- Quick mode publish ≈ 5 s (libraries install at session start).
- Full mode publish ≈ 3–6 min (libraries deploy as part of session start, +1–3 min).

### Autopause
- Default **2 minutes** of inactivity → session expires; cluster deallocates.
- Billing only while compute is active.

### Limits
- **Max 200 nodes per pool** (autoscale min/max must respect this).
- Can have multiple custom pools per workspace; pick one as default.

### Node size options (custom pools)
| Node size | vCores | Memory (GB) | Use case |
|---|---|---|---|
| Small | 4 | 32 | Lightweight dev/test |
| Medium | 8 | 64 | General workloads |
| Large | 16 | 128 | Memory-intensive jobs |
| X-Large | 32 | 256 | Demanding workloads |
| XX-Large | 64 | 512 | Largest workloads |

Choose **Memory optimized** node family in the create UI for above sizes.

### Configuration knobs
- **Autoscale**: scales between min/max nodes by activity.
- **Dynamically allocate executors**: Spark adjusts executor count within bounds.

### Creation flow
1. **Workspace settings → Spark settings**.
2. **Default pool for workspace** dropdown → **New Pool**.
3. Name + Node family + Node size.
4. Configure autoscale + dynamic executors.
5. Create.

## Native Execution Engine (NEE) — full detail

### Architecture
- **Velox** (Meta's C++ vectorized DB acceleration library).
- **Apache Gluten** (Intel — middle layer offloading JVM SQL operators to native engines).
- Columnar SIMD-accelerated path; native Parquet + Delta readers.
- **Preserves** Fabric Spark optimizations: AQE, cost-based rewrites, column pruning,
  predicate pushdown, parallel Delta snapshot loading, Z-Order, Liquid Clustering.

### Runtime / format support
- Runtime **1.3** (Spark 3.5 / Delta 3.2) and **2.0** (Spark 4.0 / Delta 4.0).
- **Runtime 1.2 is NOT supported** anymore — upgrade required; NEE disables on 1.2.
- Formats accelerated: **Parquet, Delta, CSV** (vectorized CSV parser).
- **Not accelerated**: JSON, XML.

### Best for
- Compute-intensive complex transformations / aggregations.
- Parquet/Delta/CSV.
- Columnar workloads.

### Enable

**Environment-level** (recommended):
- Open environment → **Spark compute → Acceleration → Enable native execution engine** toggle.
- Save + Publish.
- Inherited by all attached notebooks/SJDs.
- Legacy: also via Spark properties.

**Per notebook / SJD**:
```json
%%configure
{ "conf": { "spark.native.enabled": "true" } }
```

**Per query / cell**:
```sql
%%sql
SET spark.native.enabled=FALSE   -- disable for unsupported operator
```
Re-enable in next cell since cells run sequentially.

### Identifying NEE execution
- **Spark UI / History Server**: query plan node names ending in:
  - `Transformer` (e.g., `RollUpHashAggregateTransformer`, `ProjectExecTransformer`,
    `BroadcastHashJoinExecTransformer`, `ShuffledHashJoinExecTransformer`,
    `BroadcastNestedLoopJoinExecTransformer`)
  - `*NativeFileScan`
  - `VeloxColumnarToRowExec`
- **`df.explain()`** → look for the same suffixes.
- **Gluten SQL/DataFrame tab** in Spark UI → query table shows native vs JVM node counts.
- **Query graph** — green = NEE, light blue = JVM.
- **Spark Advisor** alerts when fallback occurs.

### Limitations
| Limitation | Detail |
|---|---|
| UDFs | Not supported; falls back |
| `array_contains` | Not supported |
| Structured Streaming | Not supported |
| File formats | JSON, XML not accelerated |
| ANSI SQL mode | Falls back if enabled |
| Date filter type mismatch | `CAST(col AS DATE) = '2024-05-20'` — match types both sides |
| `DECIMAL → FLOAT` cast | Velox direct int128_t cast may round differently from Spark string-parse path |
| Unrecognized timezone | NEE fails; JVM Spark would tolerate (`"-08:00"` example) |
| `round()` | Uses `std::round` — differs from Spark rounding |
| Duplicate map keys | Skips check when `spark.sql.mapKeyDedupPolicy=EXCEPTION`; `map(1,'a',1,'b')` succeeds when it should fail |
| `collect_list()` order under DISTRIBUTE BY/SORT BY | May differ vs JVM Spark |
| `collect_list()` / `collect_set()` intermediate type | Spark uses BINARY; NEE uses ARRAY — planning compatibility issues possible |
| Managed private endpoints | Need **separate** managed PEs for both `blob.core.windows.net` and `dfs.core.windows.net`, even if same storage account |

### Performance expectations
- Up to **6× faster** on TPC-DS @ SF1000 with Delta.
- ~83% compute-cost saving in benchmarks (workload dependent).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/configure-starter-pools
- https://learn.microsoft.com/en-us/fabric/data-engineering/create-custom-spark-pools
- https://learn.microsoft.com/en-us/fabric/data-engineering/native-execution-engine-overview
