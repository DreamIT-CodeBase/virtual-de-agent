# 26 · Team incremental pattern — config-table watermark

> **Status:** Team-authored convention (not from Microsoft Learn). This is the
> distributable's canonical incremental-ingest pattern. New Bronze and Silver
> notebooks SHOULD adopt this approach.

The pattern is demonstrated end-to-end in
[notebooks/bronze/examples/brz_pokemon_ingest.template.ipynb](../notebooks/bronze/examples/brz_pokemon_ingest.template.ipynb).

---

## Why this pattern

A per-source **config table** carries three things:
1. The source endpoint or path (so the notebook is generic across sources)
2. The current watermark (`last_offset`, `last_run_at`)
3. An on/off switch (`is_active`) so a source can be paused without code change

The notebook reads its row at start, decides whether new data exists, ingests,
then updates the row. Restarts and back-fills are safe because the watermark
lives in Delta with full transaction history.

**Why not `last_modified` columns or CDC?** Many public APIs and SaaS sources
don't expose them reliably. A monotonically increasing offset (or a date cursor)
is the lowest-common-denominator that always works.

---

## Schema

```python
from pyspark.sql.types import (
    StructType, StructField, StringType, IntegerType,
    TimestampType, BooleanType
)

CONFIG_SCHEMA = StructType([
    StructField('source_name',  StringType(),    False),  # primary key
    StructField('source_url',   StringType(),    False),  # endpoint or root path
    StructField('batch_size',   IntegerType(),   False),  # pagination size
    StructField('load_type',    StringType(),    False),  # 'incremental' | 'full'
    StructField('last_offset',  IntegerType(),   False),  # watermark
    StructField('last_run_at',  TimestampType(), True),   # nullable on first run
    StructField('is_active',    BooleanType(),   False),  # pause without code change
])
```

Stored at `Tables/<domain>_ingest_config` in the Bronze lakehouse.

---

## Lifecycle

```
┌─────────────────────────────────────────────────────────────────┐
│ 1.  Read config row for source_name                             │
│     ─ Bootstrap defaults if table or row missing                │
│ 2.  Probe API (limit=1) for current `count`                     │
│ 3.  if api_total <= last_offset:                                │
│       notebookutils.notebook.exit('NO_NEW_DATA')                │
│ 4.  Paginate from last_offset → api_total                       │
│ 5.  Build DataFrame, add audit columns                          │
│ 6.  Write to Files/<domain>/<entity> AND Tables/<source_name>   │
│     (twin-write — see below)                                    │
│ 7.  MERGE config row: last_offset = api_total, last_run_at = now│
└─────────────────────────────────────────────────────────────────┘
```

Each step wrapped in `try/except` with `logger.info('Step completed successfully: <name>')`.

---

## Twin-write rationale

Bronze writes the same DataFrame to **both** `Files/<domain>/<entity>` and
`Tables/<source_name>`:

| Path | Purpose |
|---|---|
| `Files/<domain>/<entity>` | Raw access via OneLake; survives table renames; partitioned by `year`/`month`/`day` for time-travel queries |
| `Tables/<source_name>` | Auto-registers as a managed Delta table — visible to the SQL endpoint, Power BI, and `spark.read.table()` |

This is harmless in Fabric: V-Order is enabled by default on both, OneLake
de-duplicates underlying parquet, and the SQL endpoint discovers the Tables/
copy automatically. See [02-lakehouse.md](02-lakehouse.md) and
[24-lakehouse-and-delta-default.md](24-lakehouse-and-delta-default.md).

---

## Why a `_template_bronze_ingest.template.ipynb` exists alongside this

The starter template at
[notebooks/bronze/_template_bronze_ingest.template.ipynb](../notebooks/bronze/_template_bronze_ingest.template.ipynb)
is a **simpler** pattern: read source → audit columns → twin-write. It's the
right starting point for **stateless** sources (full reloads, file drops).

Use the **config-table watermark** pattern (this file) when the source supports
incremental queries — almost always preferred for APIs and large file landings.

---

## Bootstrap-on-empty contract

The first run of any source must succeed without a pre-created config table or
row. The notebook MUST:

1. Detect missing table → create with `mode('overwrite')` + seed default row
2. Detect missing row for this `source_name` → append default row
3. Default values: `batch_size=100`, `load_type='incremental'`, `last_offset=0`, `last_run_at=None`, `is_active=True`

This makes the notebook self-onboarding — the engineer doesn't pre-create
state, the notebook bootstraps it.

---

## Updating the watermark — always Delta MERGE

Never `mode('overwrite')` the config table at the end of a run — concurrent
runs of other sources would clobber each other. Use:

```python
config_delta = DeltaTable.forPath(spark, config_table_path)
config_delta.alias('target').merge(
    df_new_row.alias('source'),
    'target.source_name = source.source_name'
).whenMatchedUpdateAll().whenNotMatchedInsertAll().execute()
```

---

## What the agent should do automatically

When asked to scaffold a new Bronze ingest notebook for an API source:

1. Read [notebooks/bronze/examples/brz_pokemon_ingest.template.ipynb](../notebooks/bronze/examples/brz_pokemon_ingest.template.ipynb) for the pattern shape
2. Read [.fabric/config.json](../.fabric/config.json) for workspace + lakehouse IDs
3. Generate a `*.template.ipynb` with `<WORKSPACE_ID_DEV>` / `<LAKEHOUSE_ID_BRONZE_DEV>` placeholders
4. Wire the `SOURCE_REGISTRY` and `CONFIG_SCHEMA` blocks
5. Tell the user to run `./init.sh --reapply` to render the runnable copy

For non-API sources (file drops, mounts) use the simpler starter template
instead and document why.
