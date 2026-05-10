# Lakehouse & Delta tables — Defaults, Auto-discovery, Format Notes

## What this page covers
The `lakehouse-and-delta-tables` doc focuses on **why Delta is the default** and how Fabric
treats different file formats inside a Lakehouse.

## Defaults
- Storage format for **Tables** in a Fabric Lakehouse is **Delta Lake** by default.
- Loading data via Load to Tables / pipelines / notebooks → **automatically optimized** as Delta.
- All Fabric services interop on Delta: Power BI, notebooks, pipelines, SQL endpoint.

## Why Delta
- Better performance: faster queries / processing.
- Reliability: ACID-like transactional consistency, integrity checks.
- Flexibility: structured tables AND semi-structured data sources (e.g., JSON ingest into Delta).

## Supported file formats
- **Delta Lake** — preferred; auto-optimized on write.
- **CSV** — delimited text.
- **JSON** — semi-structured.
- **Parquet** — columnar.
- **AVRO** and legacy **Hive** table formats.

> Tables shown in the Lakehouse Tables explorer are **Delta-optimized**; non-Delta files live in
> the Files area and aren't promoted as tables in the explorer.

## Fabric vs Synapse Spark configuration deltas
| Spark config | Fabric value | Synapse value | Purpose |
|---|---|---|---|
| `spark.sql.sources.default` | `delta` | `parquet` | Default table format |
| `spark.sql.parquet.vorder.default` | `true` | n/a | V-Order write (default) |
| `spark.sql.parquet.vorder.dictionaryPageSize` | `2 GB` | n/a | Dictionary page size for V-Order |
| `spark.databricks.delta.optimizeWrite.enabled` | `true` | unset (false) | Optimize Write |

Advanced users can override these per session/environment.

## Automatic table discovery
- Fabric automatically scans Lakehouse content; discovered Delta tables appear in the Tables
  section of the Lakehouse explorer.
- No manual catalog setup required.
- Tree structure for folder/schema navigation.
- Shortcut targets that resolve to Delta also appear automatically.

## Shortcuts + tables (recommended patterns)
| Target data type | Where to put the shortcut | Best practice |
|---|---|---|
| Delta Lake table | Tables section | One shortcut per table (when target has many tables) |
| Folder of files | Files section | Read with Spark using relative paths; load into Delta tables for max performance |
| Legacy Hive tables | Files section | Spark + relative paths OR `CREATE EXTERNAL TABLE` metadata reference; load into Delta for max perf |

## Maintenance behavior
What Fabric does automatically:
- Combines small files into larger ones.
- Optimizes data layout for queries.
- Manages storage to reduce costs.

When manual control is appropriate:
- Very large datasets with specific perf needs.
- Custom data organization requirements.
- Advanced analytics scenarios.
See file `04-delta-tables-and-vorder.md` for OPTIMIZE / VACUUM / Z-ORDER detail.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-and-delta-tables
