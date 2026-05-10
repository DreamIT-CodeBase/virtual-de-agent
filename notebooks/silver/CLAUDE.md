# Silver Layer — Notebook Instructions

You are writing a **Silver (cleanse & conform) notebook**. Silver reads
from Bronze, applies cleaning, validation, deduplication, and type casting,
then writes a reliable, trustworthy dataset for downstream consumers.

---

## Silver Contract

| Rule | Detail |
|------|--------|
| Read from Bronze only | Never read directly from source systems |
| Clean, don't enrich | Apply cleaning rules — no business aggregations yet |
| Strong typing | Cast all columns to correct types explicitly |
| Deduplicate | Use window-based dedup on natural key + updated_at |
| Merge / upsert | Use Delta MERGE for incremental loads — not full overwrites |
| SLA columns | Add `_silver_updated_at` audit column |

---

## Standard Silver Transform Sequence

Always follow this order — document each step with a comment:

```python
# Step 1: Read from Bronze
df_raw = spark.read.format("delta").load(bronze_path)
logger.info(f"Bronze rows read: {df_raw.count()}")

# Step 2: Cast types
df_typed = df_raw.withColumn("order_date", F.to_date("order_date", "yyyy-MM-dd")) \
                 .withColumn("amount", F.col("amount").cast(DoubleType())) \
                 .withColumn("customer_id", F.col("customer_id").cast(IntegerType()))

# Step 3: Null checks on critical columns
critical_cols = ["customer_id", "order_date", "amount"]
null_counts = {c: df_typed.filter(F.col(c).isNull()).count() for c in critical_cols}
logger.info(f"Null counts: {null_counts}")
df_clean = df_typed.dropna(subset=critical_cols)

# Step 4: Standardise strings
df_clean = df_clean.withColumn("email", F.lower(F.trim(F.col("email"))))

# Step 5: Deduplicate
window = Window.partitionBy("customer_id").orderBy(F.col("updated_at").desc())
df_deduped = (df_clean
              .withColumn("row_num", F.row_number().over(window))
              .filter(F.col("row_num") == 1)
              .drop("row_num"))

# Step 6: Add Silver audit column
df_silver = df_deduped.withColumn("_silver_updated_at", F.current_timestamp())

# Step 7: Merge into Silver Delta table
delta_table = DeltaTable.forPath(spark, silver_path)
delta_table.alias("target").merge(
    df_silver.alias("source"),
    "target.customer_id = source.customer_id"
).whenMatchedUpdateAll().whenNotMatchedInsertAll().execute()

logger.info("Silver merge complete")
```

---

## Validation Rules
- Reject negative amounts unless the domain explicitly allows them
- Email columns: validate format with regex if used as a key
- Date columns: reject dates before 2000-01-01 or in the future (flag, don't drop)
- ID columns: must be non-null and non-zero

---

## Silver Target Path Pattern
```python
silver_path = f"abfss://silver@<storage>.dfs.core.windows.net/<domain>/<entity>"
```

---

## What NOT to do in Silver
- Do not aggregate or compute KPIs — that belongs in Gold
- Do not join multiple entities — Silver tables are single-entity
- Do not read from source systems directly
- Do not use full overwrite unless reprocessing historical data (document why)
