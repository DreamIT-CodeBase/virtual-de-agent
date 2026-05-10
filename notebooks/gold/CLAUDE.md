# Gold Layer — Notebook Instructions

You are writing a **Gold (serving) notebook**. Gold reads from Silver,
applies business logic, joins, and aggregations to produce datasets
optimised for consumption by analysts, BI tools, and ML models.

---

## Gold Contract

| Rule | Detail |
|------|--------|
| Read from Silver only | Never read Bronze directly into Gold |
| Business logic lives here | Joins, aggregations, KPIs, derived metrics |
| Optimised for reads | Partition and Z-order for query patterns |
| Overwrite or append | Full overwrite for aggregated tables; document the choice |
| Semantic naming | Column names should be human-readable business terms |

---

## Standard Gold Aggregation Pattern

```python
# Step 1: Read Silver tables
df_orders = spark.read.format("delta").load(silver_orders_path)
df_customers = spark.read.format("delta").load(silver_customers_path)

# Step 2: Join
df_joined = df_orders.join(df_customers, on="customer_id", how="left")

# Step 3: Business logic / derived columns
df_enriched = df_joined.withColumn(
    "revenue_net",
    F.col("amount") - F.col("discount_amount")
)

# Step 4: Aggregate
df_gold = (df_enriched
           .groupBy("region", "year", "month")
           .agg(
               F.sum("revenue_net").alias("total_revenue"),
               F.count("order_id").alias("order_count"),
               F.avg("revenue_net").alias("avg_order_value"),
               F.countDistinct("customer_id").alias("unique_customers")
           ))

# Step 5: Add Gold audit column
df_gold = df_gold.withColumn("_gold_updated_at", F.current_timestamp())

# Step 6: Write — full overwrite for aggregation tables
(df_gold.write
 .format("delta")
 .mode("overwrite")
 .option("overwriteSchema", "true")
 .partitionBy("year", "month")
 .save(gold_path))

# Step 7: Optimize for BI query patterns
spark.sql(f"OPTIMIZE delta.`{gold_path}` ZORDER BY (region)")

logger.info(f"Gold rows written: {df_gold.count()}")
```

---

## Z-Order Guidelines
- Z-order on columns that appear in WHERE clauses most often
- Typical candidates: `region`, `date`, `product_id`, `customer_segment`
- Run OPTIMIZE after every full overwrite

---

## Column Naming for Gold (business-readable)
| Avoid | Use instead |
|-------|-------------|
| `amt` | `total_revenue` |
| `cnt` | `order_count` |
| `cust_id` | `customer_id` |
| `dt` | `transaction_date` |

---

## Gold Target Path Pattern
```python
gold_path = f"abfss://gold@<storage>.dfs.core.windows.net/<domain>/<aggregation_name>"
```

---

## What NOT to do in Gold
- Do not read from Bronze or source systems
- Do not apply data quality rules — Silver should already be clean
- Do not use non-deterministic functions without documenting why
- Do not leave temp/intermediate DataFrames persisted to storage
