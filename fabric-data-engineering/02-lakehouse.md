# Lakehouse — Concept, Creation, Schemas, SQL Endpoint, Sharing

## Concept
A Fabric **lakehouse** combines a data lake's scalability with warehouse-style querying:
- One copy of data for **engineering + analytics** workloads.
- **Delta Lake** format → ACID, schema enforcement, time travel.
- **Spark** (Python/Scala/SQL/R) for engineers, **T-SQL** for analysts via auto-provisioned **SQL analytics endpoint**.
- Built-in integration with Power BI, pipelines, dataflows, OneLake shortcuts (incl. **cross-tenant data sharing**).

## Creating a lakehouse
Prereqs: workspace on a trial or paid capacity, **Contributor+** workspace role.

Portal flow:
1. Workspace → **+ New item** → search **Lakehouse**.
2. Provide name, choose target workspace.
3. **Lakehouse schemas** checkbox — checked by default; uncheck for a flat (non-schema) lakehouse.
4. (Optional) Sensitivity label if Purview policies are configured.
5. **Create**.

Auto-provisioned siblings on creation:
- **SQL analytics endpoint** (read-only T-SQL over Delta tables).
- **Default semantic model** (for Power BI reporting).

REST: `POST https://api.fabric.microsoft.com/v1/workspaces/{workspaceId}/lakehouses`
```json
{
  "displayName": "Lakehouse_created_with_schema",
  "description": "A schema enabled lakehouse.",
  "creationPayload": { "enableSchemas": true }
}
```
Schemas are **not** enabled by default through the REST API — you must explicitly send
`"enableSchemas": true`.

## Deleting a lakehouse
- Permanent: removes lakehouse + data + SQL endpoint + semantic model.
- Cannot delete if other items reference it (e.g., as pipeline source). Remove references first.
- Accidentally deleted **files inside** a lakehouse may be recoverable for **7 days** via OneLake soft delete.

## Lakehouse structure
Two top-level folders:
- **Tables/** — managed area; Fabric auto-discovers Delta tables placed here, validates format,
  extracts metadata (columns, types, compression, partitioning), and registers them in the metastore.
  Only Delta is recognized here.
- **Files/** — unmanaged landing zone for raw / non-Delta / unstructured data.

Anything dropped under `Tables/` that isn't Delta lands in an **Unidentified** subsection (e.g.,
broken shortcuts, non-Delta written via OneLake API, unexpected nested folders). You can delete
or move them to `Files/`.

## Lakehouse Explorer (portal)
Two areas: explorer pane (left) + main view (right) + ribbon (top).

Capabilities:
- **Tables view ↔ File view** toggle on a selected table; file view shows `/Tables/schema/table/`
  underlying Delta + Parquet files.
- **Table deep links**: per-table copyable URL → opens explorer with that table previewed.
- **Reference lakehouses**: add multiple lakehouses to one explorer; only one is **primary** —
  ribbon actions apply to it. Any can be promoted to primary.
- **Filter/Sort/Search**: schemas/tables in pane; files/folders in main view.
- **Download files** from Tables files or Files (with permissions). Downloads carry MIP labels for
  supported formats. Requires tenant setting **OneLake → Users can access data stored in OneLake
  with apps external to Fabric** to be ON.
- **SQL analytics endpoint** dropdown in top-right of ribbon to switch into T-SQL editor.
- File preview: jpg/jpeg/png/bmp/gif/svg, txt/js/ts/tsx/py/json/xml/css/mjs/md/html/ps1/yaml/yml/log/sql.
  CSV gets a tabular table view.

## Schemas in a lakehouse
- Group tables into named collections (`sales`, `marketing`, …) — replaces flat list.
- Default schema **`dbo`** always exists in schema-enabled lakehouses; cannot be renamed/removed.
- Schema name: only letters, digits, underscores.
- Required for: schema-level access control (with row/column-level security), schema shortcuts,
  cross-workspace four-part queries, **materialized lake views**, etc.

Create:
- Portal: hover **Tables** → `…` → **New schema**.
- Save table to specific schema:
  ```python
  df.write.mode("overwrite").saveAsTable("marketing.productdevelopment")
  ```
  Without schema name → goes to `dbo`.

Four-part naming (cross-workspace Spark SQL):
```sql
SELECT *
FROM ops_workspace.hr_lakehouse.hrm.employees AS e
JOIN global_workspace.corporate_lakehouse.company.departments AS d
  ON e.deptno = d.deptno;
```
Mixing schema- and non-schema lakehouses is supported; reference non-schema as
`workspace.lakehouse.table`. You may pre-write code as `workspace.lakehouse.dbo.table` (Spark
accepts it even if `dbo` doesn't exist yet on a non-schema lakehouse) to ease future migration.

Limitations of schema-enabled lakehouses:
- Cannot be **shared directly** through workspace-level sharing → workaround: shortcuts in a
  lakehouse where the user has a workspace role.
- External ADLS table metadata not directly supported → use **OneLake shortcuts** instead.
- No automated migration tool yet from non-schema → schema-enabled.

For notebooks: **the default lakehouse** must be schema-enabled (or none selected) to use
schema syntax; tables drag-and-drop generates schema-qualified code snippets.

**Schema shortcuts** — create a new schema that points at:
- A schema in another Fabric lakehouse, OR
- A folder of Delta tables on external ADLS Gen2.
Local tables can coexist with the shortcut tables in the same schema.

## SQL analytics endpoint (essentials)
- Auto-created with the lakehouse.
- Read-only T-SQL surface (DQL only; views and TVFs allowed; no DML; limited DDL).
- Only **Delta tables** show up — including Delta reached via shortcuts in `Tables/`.
- Power BI: a **default semantic model** is provisioned for direct reporting.
- Sharing the lakehouse also shares the SQL endpoint.

## Sharing & permissions
By default sharing grants **Read** on lakehouse + SQL endpoint. Sharing **does not** grant write
permissions. Workspace **Admin/Member** can share by default; **Contributor/Viewer** require
explicit `Share` (reshare) permission.

Optional permissions to add when sharing:
| Permission | Effect |
|---|---|
| Read | Open the shared item |
| Read all with SQL analytics endpoint | T-SQL data read without SQL access policy |
| Read all with Apache Spark | Read via Spark and OneLake APIs |
| SubscribeOneLakeEvents | Receive OneLake events for the lakehouse |

`Read all with Apache Spark` is **additive** to `Read`. To access via the lakehouse URL (not just
the SQL endpoint URL), users need `Read all with Apache Spark` in addition to the SQL endpoint
permission.

Permission propagation: changes can take up to **2 hours** for already-signed-in users.

### Workspace roles applied to lakehouse
| Role | Create | Read | Update | Delete |
|---|---|---|---|---|
| Admin | ✔ | ✔ | ✔ | ✔ |
| Member | ✔ | ✔ | ✔ | ✔ |
| Contributor | ✔ | ✔ | ✔ | ✔ |
| Viewer | | ✔¹ | | |

¹ Viewer can only read via SQL analytics endpoint, **and only if the SQL access policy grants
read on the required tables**.

### Folder-level access control (preview)
- **OneLake security** lets you create custom **roles** in a lakehouse with **read-only**
  permissions on specific folders.
- Inheritable to subfolders.
- Per role: assign users / security groups, or auto-assign based on workspace role.
- Write must still come from workspace Contributor+ role.
- Enable: ribbon → **Manage OneLake security (preview)** → enable data access roles → New role.

### Troubleshooting
- Can't share: ensure share permission (Admin/Member or explicit Share).
- Users can open the item but can't query: missing the `Read all with SQL analytics endpoint`
  or `Read all with Apache Spark` permission.
- Old access lingering: up to ~2h propagation; ask user to refresh/sign-in.
- Users with only `Read all with SQL analytics endpoint` cannot use the **Lakehouse URL** —
  must add Spark read permission.

## Multitasking & accessibility
- Browser-tab design preserves running operations across tabs.
- Toast notifications scoped per lakehouse.
- Accessibility: screen-reader support, alt text, labeled fields, text reflow, full keyboard nav.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-overview
- https://learn.microsoft.com/en-us/fabric/data-engineering/create-lakehouse
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-schemas
- https://learn.microsoft.com/en-us/fabric/data-engineering/navigate-lakehouse-explorer
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-sharing
- https://learn.microsoft.com/en-us/fabric/data-engineering/workspace-roles-lakehouse
