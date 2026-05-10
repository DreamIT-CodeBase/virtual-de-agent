# Glossary & Gotchas — Fabric Data Engineering

## Acronyms / glossary
| Term | Meaning |
|---|---|
| **AQE** | Adaptive Query Execution (Spark) |
| **BHJ** | Broadcast Hash Join |
| **BNLJ** | Broadcast Nested Loop Join |
| **CLS** | Column-Level Security |
| **CTAS** | Create Table As Select |
| **CU** | Capacity Unit (1 CU = **2 Spark vCores**, with 3× burst on most SKUs) |
| **DAG** | Directed Acyclic Graph (notebook reference graph in `runMultiple`) |
| **DE** | Data Engineering |
| **EOSA** | End-of-Standard-Available (runtime support tier) |
| **HC** | High Concurrency |
| **MLV** | Materialized Lake View |
| **NEE** | Native Execution Engine (Gluten + Velox) |
| **OPDG** | On-Premises Data Gateway |
| **OneLake** | Tenant-wide single virtual data lake |
| **REPL core** | Per-workload isolation unit inside an HC session |
| **RLS** | Row-Level Security |
| **SIMD** | Single-Instruction Multiple-Data (vectorized exec) |
| **SJD** | Spark Job Definition |
| **SMJ** | Sort-Merge Join |
| **SP** | Service Principal (Entra app reg) |
| **TDS** | Tabular Data Stream (T-SQL wire protocol) |
| **VFS** | Virtual File System (VS Code remote mode) |
| **WI** | Workspace Identity |

## Hard-numbered limits
| Resource | Limit |
|---|---|
| Notebook resource folder total | 500 MB |
| Notebook single resource file | 100 MB |
| Notebook resource items | 100 |
| Git resources commit limit | 50 MB |
| Shortcuts per item | 100,000 |
| Shortcuts per OneLake path | 10 |
| Direct shortcut chains | 5 |
| Shortcut cache file size cutoff | 1 GB (>1 GB not cached) |
| Shortcut cache retention | 1–28 days |
| Custom pool max nodes | 200 |
| Starter pool max nodes (F2048) | 200 |
| HC notebooks per session (default) | 5 |
| HC notebooks per session (max) | 50 |
| Custom pool autopause default | 2 minutes |
| Autotune convergence | ~20–25 iterations |
| T-SQL notebook history retention | 30 days |
| T-SQL notebook query text length | 8,000 chars |
| Pipeline schedules per pipeline | 20 |

## Common gotchas

### Lakehouse / shortcut
- **Tables/ shortcuts only at top level**, not in subdirs.
- Shortcut name with **spaces** → not recognized as Delta table.
- Shortcut to Delta **in Files/** → invisible to SQL endpoint.
- Cross-workspace deployment may need manual rebind of default lakehouse ID.
- Power BI DirectLake-over-SQL with Delegated identity passes **owner** identity, not caller, to shortcut targets.

### Notebooks
- **Frozen cell status NOT preserved** during deployment.
- Inline `%pip install` restarts the Python interpreter → variables defined before are **lost**. Put pip cells at top.
- `%pip install` **disabled in pipeline runs by default**; enable via `_inlineInstallationEnabled = true` per activity (not recommended for prod).
- `%pip install` **NOT supported in HC mode** or notebook-reference runs.
- **Relative paths NON-functional** in HC sessions.
- **Each T-SQL cell runs in its own session** — vars/temp objects don't cross cells.
- T-SQL notebook: **no parameter cell**, **no service principal auth**, **no snapshot**, no inside-pipeline monitor URL.

### Git / Deployment
- Notebook is stored as `notebook-content.py` (or `.sql`), **not `.ipynb`**.
- **Cell outputs NOT in Git**.
- Don't manually edit `notebook-settings.json` or `fs-settings.json`.
- Only the `.gitignore` in **built-in resources root** takes effect.
- Environment Resources folder **not yet supported** in Git or deployment pipelines.
- Deployment rules **must be set on target stage** (Test/Prod), not Dev.
- Deployment rule overrides auto-binding when both apply.

### Performance / pools
- Autotune is **Runtime 1.2 only**; NEE requires **1.3+**. The two cannot overlap.
- Autotune doesn't run in HC mode or with Private Endpoint.
- Custom pool live + Full mode env → ~5s start; without live pool → ~3 min.
- For NEE with managed PEs to storage, configure **separate PEs** for `blob.` and `dfs.` even if same storage account.

### Native Execution Engine pitfalls
- UDFs / `array_contains` / structured streaming → fall back to JVM.
- ANSI SQL mode → fall back.
- Date column compared to string literal → cast to DATE explicitly.
- Decimal → Float casts may round differently.
- Unrecognized timezones (`"-08:00"`) → NEE fails (JVM tolerates).
- `round()` follows `std::round` semantics, not Spark.
- `collect_list()` order can differ vs Spark JVM under DISTRIBUTE BY/SORT BY.

### Materialized lake views
- **Schema name cannot be all-uppercase**.
- No DML on MLVs.
- No time travel inside defining SELECT.
- No UDFs in defining SELECT.
- No temp views as sources.
- **Session-level Spark properties don't apply during scheduled refresh** — set at lakehouse/workspace level.
- South Central US region currently **excluded**.

### Pipelines / orchestration
- Schedule requires both start AND end date — set far-future to keep alive.
- Failure notifications **not sent for on-demand runs** (only scheduled).
- Interval-based schedules (preview) **cannot be edited / disabled** — delete and re-create.
- Time-slice monitoring & backfill not yet available for interval schedules.
- Notebook activity session reuse needs **HC mode enabled** + **session tag**.

### Identity / security
- `Read all with SQL analytics endpoint` ≠ `Read all with Apache Spark`.
- Admin/Member/Contributor **bypass** OneLake security roles; only Viewers + item-Read users are restricted.
- Default `DefaultReader` role exposes lakehouse data to ReadAll users — delete to lock down.
- OneLake audit logs **don't** capture reads or Fabric-workload requests.

## Anti-patterns
- Storing many small files (<128 MB) in Delta tables → run OPTIMIZE.
- Skipping VACUUM forever → bloat. Default retention = 7 days.
- Disabling V-Order on heavy Power BI tables → DirectLake regression.
- Editing `fs-settings.json` / `notebook-settings.json` directly in Git.
- Mixing default lakehouse environments without auto-binding for cross-workspace deployment.
- Setting session Spark conf and expecting MLV scheduled refresh to honor it.
- Using `%pip` in production pipelines (unstable dependency tree run-to-run).
- Running OPTIMIZE/VACUUM via SQL endpoint (not supported — use notebook / SJD / Maintenance UI).
- Using custom pool without live-pool config when fast startup matters (3 min vs 5 s).

## Migration notes
- Coming from Synapse Spark? Some `spark.synapse.*` configs no longer apply; Fabric's
  Vegas cache uses `spark.synapse.vegas.useCache` but defaults differ.
- Coming from Azure Data Factory? Storage event triggers behave similarly but routed via
  Eventstream + Data Activator (Reflex items).
- Coming from Databricks? Notebooks are stored as `notebook-content.py`, not `.ipynb`;
  Delta defaults include V-Order; runtime versions are independent.

## Source URLs
- (consolidated from all sibling files in this folder)
