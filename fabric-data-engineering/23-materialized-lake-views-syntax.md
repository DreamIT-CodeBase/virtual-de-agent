# Materialized Lake Views — Spark SQL Syntax Reference

## Create
```sql
CREATE [OR REPLACE] MATERIALIZED LAKE VIEW [IF NOT EXISTS]
  [workspace.lakehouse.schema].MLV_Identifier
  [(
    CONSTRAINT cname1 CHECK (expr1) [ON MISMATCH DROP | FAIL],
    CONSTRAINT cname2 CHECK (expr2) [ON MISMATCH DROP | FAIL]
  )]
  [PARTITIONED BY (col1, col2, ...)]
  [COMMENT "description"]
  [TBLPROPERTIES ("k1"="v1", ...)]
AS
  SELECT ...;
```

Notes:
- Workspace name with spaces → backticks: `` `My Workspace`.lh.sch.view ``.
- **Names case-insensitive** — auto-lowercased (`MyTestView` → `mytestview`).
- `OR REPLACE` and `IF NOT EXISTS` are mutually exclusive.
- Defining query may reference tables and **other materialized lake views** — but **not** temp views.

### Argument summary
| Param | Behavior |
|---|---|
| `OR REPLACE` | Overwrites existing |
| `IF NOT EXISTS` | Skip if exists; no error |
| `MLV_Identifier` | Name; can be 4-part `workspace.lakehouse.schema.name` |
| `CONSTRAINT ... CHECK` | Per-row data quality rule |
| `ON MISMATCH DROP \| FAIL` | DROP silently removes bad row; FAIL aborts refresh. **Default = FAIL** |
| `PARTITIONED BY` | Partition columns for pruning |
| `COMMENT` | Free-text metadata |
| `TBLPROPERTIES` | Key-value metadata |

### Examples
With constraint, partitioning, replace:
```sql
CREATE OR REPLACE MATERIALIZED LAKE VIEW silver.cleaned_order_data (
  CONSTRAINT valid_quantity CHECK (quantity > 0) ON MISMATCH DROP
)
PARTITIONED BY (category)
COMMENT "Cleaned order data joined from products and orders"
AS
SELECT
  p.productID, p.productName, p.category,
  o.orderDate, o.quantity, o.totalAmount
FROM bronze.products p
INNER JOIN bronze.orders o ON p.productID = o.productID;
```

Idempotent deploy:
```sql
CREATE MATERIALIZED LAKE VIEW IF NOT EXISTS silver.products_with_sales AS
SELECT
  p.productID, p.productName, p.category,
  CASE WHEN COUNT(o.orderID) OVER (PARTITION BY p.productID) > 0
       THEN TRUE ELSE FALSE END AS has_sales
FROM bronze.products p
LEFT JOIN bronze.orders o ON p.productID = o.productID;
```

## List
```sql
SHOW MATERIALIZED LAKE VIEWS IN <schema>;
SHOW MATERIALIZED LAKE VIEWS FROM <schema>;
```

## Show DDL
```sql
SHOW CREATE MATERIALIZED LAKE VIEW MLV_Identifier;
```

## Update
- Definition is **immutable**. To change SELECT / constraints / partitioning → drop and re-create.
- Only **rename** is supported via ALTER:
```sql
ALTER MATERIALIZED LAKE VIEW MLV_Identifier RENAME TO MLV_Identifier_New;
```

## Delete
```sql
DROP MATERIALIZED LAKE VIEW MLV_Identifier;
```
Drop or rename affects **lineage view** and **scheduled refresh** — update dependent MLVs accordingly.

## Limitations
| Limit | Detail |
|---|---|
| Schema names | All-uppercase schema names not supported (use mixed/lower case) |
| DML | No `INSERT` / `UPDATE` / `DELETE` against MLV — data only via SELECT |
| Time travel | `VERSION AS OF` / `TIMESTAMP AS OF` not allowed in defining SELECT |
| UDFs | Not supported in defining SELECT |
| Temp views | Cannot reference temp views as sources |
| Session Spark conf | `spark.conf.set(...)` is **NOT applied during scheduled refresh** — set at lakehouse/workspace level |

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/create-materialized-lake-view
