# Materialized Lake Views (MLV)

## What they are
**Materialized lake views** are persisted SQL transformations stored as **Delta tables in OneLake**
that auto-refresh on schedules or events. They turn complex lakehouse transformations into
fast, query-ready assets.

Major advantages:
- Declarative pipelines for predictable deployments.
- Optimal refresh strategy for performance and cost.
- Built-in **data quality** constraints.
- Built-in **dependency** management and **monitoring/lineage**.

## When to use vs avoid
**Use MLVs when:**
- Frequently accessed aggregations (daily totals, monthly KPIs).
- Complex joins across large tables, queried often, requiring consistent snapshots.
- Declarative data quality rules across consumers.
- Reporting datasets combining many sources, auto-refresh on source change.
- **Medallion architecture** (bronze → silver → gold defined in SQL).

**Avoid MLVs when:**
- One-time / rarely-accessed queries.
- Simple, already-fast transformations.
- Non-SQL logic (ML inference, API calls, complex Python) — use notebooks.
- Sub-second updates required → use Real-Time Intelligence.

> Currently NOT available in **South Central US** region. Requires **schema-enabled lakehouse**.

## Lifecycle (4 stages)
1. **Create** — write SQL `CREATE MATERIALIZED LAKE VIEW`; Fabric stores definition + materializes Delta.
2. **Refresh** — on source change, decision engine picks **incremental / full / skip**.
   Source change detection uses **Change Data Feed** by default.
3. **Query** — downstream queries hit the materialized Delta directly.
4. **Monitor** — refresh history, status, data quality metrics, dependency lineage.

## Authoring options
| Mode | How |
|---|---|
| **SQL** | `CREATE MATERIALIZED LAKE VIEW …` in lakehouse editor |
| **PySpark (preview)** | DataFrameWriter from notebooks. Supports data quality constraints, table properties, scheduled refresh. **Full refresh only** currently. |

## Capabilities

### Automatic refresh optimization
Decision engine selects:
- **Incremental** — process new/changed data.
- **Full** — rebuild entirely.
- **Skip** — no source change.

Optimal refresh supports:
- `GROUP BY` aggregations.
- Left-outer and semi joins.
- CTEs.

### Built-in data quality
```sql
CONSTRAINT valid_sales CHECK (sales_amount > 0) ON MISMATCH DROP
```
- `ON MISMATCH DROP` — rows that violate the rule are dropped (further actions exist; consult
  Spark SQL reference for materialized lake views).

### Dependency management
- MLV referencing another MLV / table → Fabric detects and orders execution automatically.
- Visual dependency graph; refresh ordering enforced; consistency preserved across the chain.

### Monitoring & insights
- Per-MLV refresh performance + status.
- Data quality violation counts in lineage.
- Job instance / refresh history through Monitoring Hub.

## Examples

**Sales reporting (auto-refresh on source change):**
```sql
CREATE MATERIALIZED LAKE VIEW daily_sales AS
SELECT
  DATE(order_date) AS sale_date,
  region,
  SUM(amount) AS total_sales,
  COUNT(*)    AS order_count
FROM orders
GROUP BY DATE(order_date), region;
```

**Data quality:**
```sql
CREATE MATERIALIZED LAKE VIEW clean_customers (
  CONSTRAINT valid_email CHECK (email IS NOT NULL) ON MISMATCH DROP
) AS
SELECT
  customer_id,
  TRIM(customer_name) AS customer_name,
  LOWER(email)        AS email
FROM raw_customers
WHERE customer_name IS NOT NULL;
```

**Bronze → Silver:**
```sql
CREATE MATERIALIZED LAKE VIEW silver_products AS
SELECT
  product_id,
  product_name,
  category,
  CAST(price AS DECIMAL(10,2)) AS price
FROM bronze_products
WHERE price > 0;
```

## Security
- Private Link can be used to connect to MLVs (preview).

## Current limitations
- Cross-lakehouse lineage and execution features not yet supported.
- Region exclusion (South Central US).
- PySpark-authored MLV → full refresh only.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/overview-materialized-lake-view

---

## Monitoring (deep)

### Monitor Hub access
- Left nav → **Monitor** opens the Monitor Hub which lists all MLV runs.
- **Job Type** for MLV runs is `RefreshMaterializedLakeViews`.
- **Item Type** is **Lakehouse**; `Job Instance ID` corresponds to the scheduled run.
- Activity name format: `MLV_<LakehouseName>_<JobInstanceID>`.

### Sort / search / filter
- Sort: by Name, Status, Job Instance ID, Job Type, Start Time, Location.
- Filter pane (top-right): Status, Item Type, Start Time, Submitter, Location.
- Search box for keyword search across runs.

### Row-level actions
- **View details** icon → Detail pane with extended metadata.
- Clicking activity name → opens scheduled run / **lineage view**.
- **Cancel** icon → cancel an in-progress MLV run.
- Click an MLV name in lineage → drilldown to detailed Spark log view.

> Status returned by REST APIs = Monitoring Hub status. May differ from MLV run-history
> status (e.g., `Skipped` shows as `Canceled` in Monitoring Hub).

---

## Public REST API (job scheduler endpoints)

All operations are scoped to a single **Lakehouse** and use job type `RefreshMaterializedLakeViews`.
Auth via Microsoft Entra token.

Base path:
```
https://api.fabric.microsoft.com/v1/workspaces/{WORKSPACE_ID}/lakehouses/{LAKEHOUSE_ID}
```

| Action | HTTP | Path |
|---|---|---|
| Create schedule | POST | `/jobs/RefreshMaterializedLakeViews/schedules` |
| Get schedule | GET | `/jobs/RefreshMaterializedLakeViews/schedules/{scheduleId}` |
| List schedules | GET | `/jobs/RefreshMaterializedLakeViews/schedules` |
| Update schedule | PATCH | `/jobs/RefreshMaterializedLakeViews/schedules/{scheduleId}` |
| Delete schedule | DELETE | `/jobs/RefreshMaterializedLakeViews/schedules/{scheduleId}` |
| Run on demand | POST | `/jobs/RefreshMaterializedLakeViews/instances` (returns 202 + Location, Retry-After: 60) |
| List job instances | GET | `/jobs/RefreshMaterializedLakeViews/instances` |
| Get job instance | GET | `/jobs/instances/{jobInstanceId}` |
| Cancel job instance | POST | `/jobs/instances/{jobInstanceId}/cancel` |

### Schedule body shapes
```json
// Cron:
{ "enabled": true, "configuration": {
  "startDateTime":"YYYY-MM-DDTHH:mm:ss","endDateTime":"YYYY-MM-DDTHH:mm:ss",
  "localTimeZoneId":"Central Standard Time","type":"Cron","interval":10
}}
// Weekly:
{ "configuration":{"type":"Weekly","weekdays":["Monday","Tuesday"],"times":["HH:mm","HH:mm"], ...}}
// Daily:
{ "configuration":{"type":"Daily","times":["HH:mm","HH:mm"], ...}}
```

### Limits / known constraints
- **One active schedule per MLV lineage** per lakehouse.
- Job scheduler enforces max schedules per lakehouse (limit not specified).
- Job scheduler UI displays a limited number of completed/active jobs (affects historical visibility).
- Status display in Monitoring Hub may not match MLV run history terminology.

## Source URLs (added)
- https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/monitor-materialized-lake-views
- https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/materialized-lake-views-public-api
