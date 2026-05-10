# Bronze Layer — Notebook Instructions

You are writing a **Bronze (raw ingest) notebook**. Bronze is the first
layer of the medallion architecture. It ingests raw data from source
systems with minimal transformation — the goal is faithful capture, not
cleaning.

---

## Bronze Contract

| Rule | Detail |
|------|--------|
| No business logic | Raw data only — no joins, aggregations, or derived columns |
| Schema-on-read | Infer schema from source, log it, store it |
| Append only | Default write mode is append. Never overwrite Bronze. |
| Partition by arrival date | Always partition by `year`, `month`, `day` of ingestion |
| Preserve source columns | Never rename or drop source columns — add audit columns only |

---

## Audit Columns (always add these)

```python
from pyspark.sql import functions as F

df = df.withColumn("_ingest_timestamp", F.current_timestamp()) \
       .withColumn("_source_file", F.input_file_name()) \
       .withColumn("_ingestion_date", F.current_date()) \
       .withColumn("year", F.year(F.current_date())) \
       .withColumn("month", F.month(F.current_date())) \
       .withColumn("day", F.dayofmonth(F.current_date()))
```

---

## Common Source Patterns

### CSV / Parquet from ADLS
```python
source_path = "abfss://<container>@<storage>.dfs.core.windows.net/<path>"

df = (spark.read
      .format("csv")
      .option("header", "true")
      .option("inferSchema", "true")
      .option("multiLine", "true")
      .load(source_path))

logger.info(f"Source row count: {df.count()}")
logger.info(f"Source schema: {df.schema.simpleString()}")
```

### API / Event Hub (streaming)
```python
df = (spark.readStream
      .format("eventhubs")
      .options(**ehConf)
      .load())
```

---

## Bronze Target Path Pattern
```python
# OneLake (Microsoft Fabric) — workspace + lakehouse IDs come from .fabric/config.json
_onelake      = '<ONELAKE_HOST>'             # rendered from config.onelake_host
_workspace_id = '<WORKSPACE_ID_DEV>'         # rendered from config.environments.<env>.workspace_id
_lakehouse_id = '<LAKEHOUSE_ID_BRONZE_DEV>'  # rendered from config.environments.<env>.lakehouses.bronze.id

target_files_path = f'abfss://{_workspace_id}@{_onelake}/{_lakehouse_id}/Files/<domain>/<entity>'
target_table_path = f'abfss://{_workspace_id}@{_onelake}/{_lakehouse_id}/Tables/<entity>'
```

> **Distributable note.** Workspace and lakehouse GUIDs live in `.fabric/config.json`
> (gitignored). Notebooks are shipped as `*.template.ipynb` with placeholder tokens
> like `<WORKSPACE_ID_DEV>` and rendered to `*.ipynb` by `./init.sh` at setup time.
> When generating a new Bronze notebook, the agent reads `.fabric/config.json` and
> pre-fills the parameters cell directly — never hardcode a real GUID into a
> committed notebook.

---

## What to Check After Ingest
- Row count > 0
- No completely empty DataFrames
- Schema logged to notebook output
- Partition columns present and populated

---

## What NOT to do in Bronze
- Do not cast columns (leave as source types)
- Do not filter rows
- Do not join to other tables
- Do not apply business rules
- Do not deduplicate
