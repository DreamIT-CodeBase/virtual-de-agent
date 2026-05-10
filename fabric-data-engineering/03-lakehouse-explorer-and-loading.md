# Lakehouse — Loading Data, Shortcuts, Table Maintenance

## Ways to load data into a lakehouse (ordered: simplest → most advanced)

| Approach | Best for | Notes |
|---|---|---|
| **Upload files** | Small local files, no transformation | Drop-in via Lakehouse Explorer |
| **OneLake shortcuts** | Reference data without copy | See Shortcuts section |
| **Dataflow Gen2** | Small/medium data, visual transforms, 200+ connectors | Power Query interface, output to lakehouse table |
| **Data pipelines (Copy activity)** | Large-scale data movement, scheduling, eventing | Original format or convert to Delta |
| **Notebook code (Spark)** | Complex transforms or unsupported sources | Most flexible |
| **Eventstream** | Real-time event ingestion | Lakehouse as destination → Delta tables |
| **Eventstream → Eventhouse w/ OneLake availability** | High-throughput / time-series streaming | Creates Delta in OneLake; lakehouse accesses via shortcut |

Caveat: **External Delta tables created via Spark code aren't visible in the SQL analytics
endpoint**. To expose them to T-SQL, create a **shortcut in `Tables/`**.

## Load to Tables (portal flow)
Lakehouse home page → **Load to tables** (CSV or Parquet → Delta with V-Order optimization).

Combinations supported:
- Source: **single file** or **folder**.
- Target: **new table** or **existing table**.

Dialog title varies: `Load file to new table`, `Load folder to new table`, `Load file to existing
table`, `Load folder to existing table`.

Field rules:
| Field | When | Rules |
|---|---|---|
| Schema (dropdown) | New & existing | Pick destination namespace |
| New table name | New table only | Alphanumerics + `_`; up to **256 chars**; no `-` or spaces |
| Load mode | Existing table only | Append / Overwrite |
| File type | Folder paths only | All files must match selected type |
| Column header | CSV paths only | If unchecked, columns get default names `_c0,_c1,…` |
| Separator | CSV paths only | 1–8 chars; cannot include `( ) [ ] { } ' "` or whitespace |
| Resulting column names | After header handling | English letters, `_`, UTF chars; up to **128 chars**; invalid chars → `_`; if no valid name produced → load fails |

Limitation: **You cannot define an explicit column schema** through Load to tables — use a
**notebook** when you need exact column names/types.

## OneLake shortcuts in a lakehouse
A shortcut is a **pointer**, not a copy. Used to:
- Query across lakehouses/warehouses/workspaces without duplication.
- Access external storage (ADLS Gen2, S3, etc.) directly.
- Combine multi-source data into one lakehouse view.
- Reduce storage cost / staleness.

### Where to place shortcuts
| Section | Behavior |
|---|---|
| `Tables/` | **Top-level only** (no subdirs). If target is Delta → auto-registered as a table; queryable via Spark and SQL endpoint. |
| `Files/` | Any folder depth, any format. **Not** auto-registered as table; Spark can read directly. |

Menu options:
- **New table shortcut** (Tables) → single Delta table appears as table.
- **New schema shortcut** (Tables) → folder containing multiple Delta tables → appears as a
  **new schema** (requires schema-enabled lakehouse).
- **New shortcut** (Files) → arbitrary folder; not registered.

### Supported sources
**Internal** (use the **calling user's identity** for authorization):
- Lakehouses, Warehouses, KQL databases, Mirrored databases, Mirrored Azure Databricks Catalogs,
  SQL databases, Semantic models.

**External** (use a **cloud connection with stored credentials**):
- ADLS Gen2, Azure Blob Storage, Amazon S3, S3-compatible storage, Google Cloud Storage,
  Dataverse, OneDrive/SharePoint, on-prem/network-restricted (via on-prem data gateway),
  **Iceberg tables**.

### Recommended patterns
| Target type | Where to create | Practice |
|---|---|---|
| Delta Lake table | `Tables/` | One shortcut per table if multiple at target |
| Folders of files | `Files/` | Use Spark with relative paths to read direct; load into native Delta tables for max performance |
| Legacy Hive tables | `Files/` | Spark with relative paths, or `CREATE EXTERNAL TABLE`; load into native Delta for performance |

### When to shortcut vs copy
| Scenario | Choose |
|---|---|
| Data already in Fabric | Shortcut |
| External cloud storage, near-real-time | Shortcut |
| Need complex transforms before use | Copy (pipelines/dataflows/notebooks) |
| Compliance forces region | Copy (shortcuts don't move data) |
| Need full control of schema evolution / Delta maintenance | Copy (maintenance ops only on **local** tables) |

### Access control quick view
- Internal shortcut → caller's identity must have read on the target.
- External shortcut → uses connection credentials; anyone with lakehouse access reads through
  those credentials.

## Delta table maintenance (Lakehouse portal action)
Right-click a Delta table in Tables → **Maintenance** → **Run maintenance commands** dialog.

Options:
- **OPTIMIZE** (compaction): On/Off; if On → optional **Apply V-Order** (V-Order has ~15% write
  penalty on average and up to 50% additional compression).
- **VACUUM**: On/Off; remove unreferenced files older than retention threshold (default 7 days).
- **Cleanup deletion vectors**: merge transactions into Parquet, remove DV files.

Track jobs: Notifications pane (bell) for immediate status; **Monitoring hub** for full details
(activity name contains `TableMaintenance`).

### VACUUM retention
- Default retention = **7 days**.
- Portal & API maintenance requests **fail by default for retention < 7 days**.
- To allow shorter retention: in the **Spark properties of the Fabric environment** used by your
  workspace, set `spark.databricks.delta.retentionDurationCheck.enabled = false`. Be aware this
  reduces time-travel/recovery and may affect concurrent readers/writers.

Maintenance applies only to **Delta** tables; legacy Hive (Parquet/ORC/AVRO/CSV) is not supported.

For automation: run OPTIMIZE/VACUUM in notebooks or SJDs, or via **REST API** (Manage Lakehouse
with Microsoft Fabric REST API).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/load-data-lakehouse
- https://learn.microsoft.com/en-us/fabric/data-engineering/load-to-tables
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-shortcuts
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-table-maintenance
- https://learn.microsoft.com/en-us/fabric/data-engineering/navigate-lakehouse-explorer
