# OneLake Shortcuts (Deep Dive)

## What shortcuts are
Objects in OneLake pointing to other storage locations (internal or external).
Behave like **symbolic links** — independent of target. Deleting the shortcut does not
delete target data; deleting target breaks the shortcut.

- **Shortcut path** — where the shortcut appears.
- **Target path** — what it points to.

## Where shortcuts can be created
- **Lakehouses** (Tables/ and Files/ folders).
- **KQL databases** (appear in Shortcuts folder; treated as external tables).
- Created via **Fabric portal** (interactive) or **REST API** (programmatic).

## Lakehouse placement rules
| Folder | Allowed depth | Notes |
|---|---|---|
| `Tables/` | **Top level only** | No sub-directory shortcuts. Delta target → auto-detected as table. Can point to a single table or a schema folder. **Spaces in name are NOT recognized** as Delta tables. |
| `Files/` | Any depth | Any format. No table discovery. |

## Access from compute
- **Spark**: `spark.read.format("delta").load("Tables/MyShortcut")` or `spark.sql("SELECT * FROM MyLakehouse.MyShortcut")`.
- **SQL analytics endpoint**: `SELECT TOP (100) * FROM [MyLakehouse].[dbo].[MyShortcut]` (Tables/ shortcuts only).
- **KQL**: `external_table('MyShortcut') | take 100`.
- **Direct Lake** semantic models can read shortcut data.
- **Non-Fabric** apps: HTTPS via `https://onelake.dfs.fabric.microsoft.com/<workspace>/<item>/Tables/<shortcut>/<file>`.

## Shortcut types

### Internal (within OneLake / Fabric items)
Targets:
- KQL databases
- Lakehouses
- Mirrored Azure Databricks Catalogs
- Mirrored Databases
- Semantic models
- SQL databases
- Warehouses

Same workspace or cross workspace; item types of source and target need not match.
Authorization passes the **calling user's identity** to the target — user needs read on
target.

> **Identity caveat**: Power BI semantic models in DirectLake **over SQL** with
> Delegated identity, and T-SQL engines in Delegated identity mode, pass the
> **item owner's identity** to the shortcut target, not the calling user. To preserve
> caller identity, use DirectLake-over-OneLake mode or T-SQL **User identity** mode.

### External
Supported sources:
- Amazon S3
- Amazon S3-compatible
- Azure Data Lake Storage Gen2
- Azure Blob Storage
- Dataverse
- Google Cloud Storage (GCS)
- **Iceberg**
- OneDrive / SharePoint
- On-premises (via On-Premises Data Gateway / OPDG)

ADLS and S3 shortcuts use **cloud connections** for authorization — bind operation
requires permission on the connection.

## Shortcut caching (egress reduction)
- Caches read data in workspace cache; subsequent reads served from cache.
- **Retention period**: 1–28 days (resets on each access; auto-purge if not accessed).
- **Files >1 GB are NOT cached**.
- Supported source types: **GCS, S3, S3-compatible, OPDG** (and on-prem S3 with Entra SP auth).
- Enable: **Workspace settings → OneLake → Cache → On + retention period**.
- **Reset cache** button clears all cached files for that workspace.

## Limits & considerations
| Limit | Value |
|---|---|
| Shortcuts per Fabric item | 100,000 |
| Shortcuts per OneLake path | 10 |
| Direct shortcuts to other shortcut links | 5 |
| Disallowed in names/paths | `%`, `+`, non-Latin chars |
| Sync time | Near-instant; up to 1 min for Table API to detect new shortcut |

## Lineage
- Workspace lineage view shows shortcut relationships **within a single workspace**.
- Cross-workspace shortcut targets do **not** appear.
- Lineage to **Data Warehouses and Semantic Models** is not yet available.

## Deletion semantics
- Delete shortcut → only the shortcut object is removed; target data untouched.
- Delete a **file/folder inside** a shortcut → if you have target write permission, the
  underlying file/folder is **deleted in the source** (no cascade-prevention).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts
