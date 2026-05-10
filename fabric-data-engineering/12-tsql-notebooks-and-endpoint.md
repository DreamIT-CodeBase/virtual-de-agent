# T-SQL Notebooks & SQL Analytics Endpoint Usage

## T-SQL notebooks
Authoring + execution of **T-SQL** code inside the Fabric notebook surface. Targets either a
**Warehouse** or a **SQL analytics endpoint** of a lakehouse.

### Why use them
- Manage complex queries with markdown documentation alongside.
- Run T-SQL against a warehouse / lakehouse SQL endpoint without leaving the notebook UX.
- Cross-database / cross-warehouse queries.
- Use most notebook features: charts, scheduling, pipeline activity, co-authoring.

### Create a T-SQL notebook
- Workspace → **+ New item** → Notebook (default cell language becomes T-SQL when created
  through the T-SQL flow).
- From a warehouse: ribbon → **New SQL query** → **New T-SQL query notebook**.

### Add a Warehouse / SQL endpoint
- In the notebook editor → **+ Data sources** → **Warehouses** → pick from data hub.
- Multiple warehouses/endpoints can be added; **set one as primary** (`...` → Set as primary).
- Three-part naming uses primary warehouse as default if unspecified.

### Cell semantics (important)
- **Each T-SQL code cell runs in a separate session** — variables/temp objects from one cell
  are not available in another cell.
- You can highlight a subset of code in a cell and only run that selection (also a new session).
- Run via cell Run button or **Run all** in toolbar.

### Code templates (object explorer right-click)
- Select top 100
- Create table
- Create as select
- Drop
- Drop and create

### Working with results
- Message panel → execution summary.
- Results pane lists the returned records.
- Multiple result sets supported; switch via dropdown.
- **Inspect** button → charts visualizing column data quality and distribution.
- **Save as table** (CTAS): select query text → save selected query result to a table.
- **Save as view**: select query text → create a view. **CREATE VIEW does not support
  three-part naming** → view always created in primary warehouse (set warehouse as primary first).

### Cross-warehouse queries
- Use three-part naming: `database.schema.table`.
  - Database = warehouse / SQL endpoint name.
  - Schema = schema name.
  - Table = table name.

### Mixing languages
- Notebook can contain non-T-SQL cells (e.g., PySpark). When using **Run all**, you'll be
  prompted whether to skip non-T-SQL cells.

### Monitoring T-SQL runs
- Notebook **Run** menu → **Recent Run** → **T-SQL** tab. Shows queries up to **30 days**.
- Filters: status / submit time / search by keyword.
- Per query columns:
  | Column | Notes |
  |---|---|
  | Distributed statement Id | Unique ID |
  | Query text | up to 8,000 chars |
  | Submit time (UTC) | Request arrival |
  | Duration | Execution time |
  | Status | Running / Succeeded / Failed / Canceled |
  | Submitter | User or system identity |
  | Session Id | Links query to a user session |
  | Default warehouse | Warehouse that accepted the query |
- Historical queries can take up to **15 minutes** to appear under load.

### Current limitations
- **Parameter cell not supported** — pipeline/scheduler parameters cannot be used in T-SQL notebook.
- **Monitor URL inside pipeline execution** not yet supported.
- **Snapshot feature** not yet supported.
- **Service principal authentication NOT supported** in T-SQL notebooks (use user identity).

## SQL analytics endpoint (more detail beyond file 02)
- Auto-created with each lakehouse.
- T-SQL DQL surface; views and TVFs supported. **No DML; limited DDL.**
- Default semantic model auto-provisioned for Power BI direct reporting.
- Only **Delta tables** are visible — including those exposed via shortcuts in `Tables/`.
- Shortcuts to Delta tables placed in Files/ are **not** visible to the SQL endpoint.
- Sharing the lakehouse also shares the SQL endpoint surface.
- Permissions:
  - `Read all with SQL analytics endpoint` for endpoint-only access.
  - `Read all with Apache Spark` to also access via Lakehouse URL/Spark/OneLake APIs.
- Run T-SQL OPTIMIZE/VACUUM is **not** supported here (use notebooks/SJD/Maintenance UI).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/author-tsql-notebook
