# Fabric Data Engineering — Overview & Lakehouse vs Warehouse Decision

## What is Data Engineering in Microsoft Fabric?
Data Engineering in Microsoft Fabric lets users design, build, and maintain infrastructures
to **collect, store, process, and analyze large volumes of data**. It is one of the
**workloads** of Fabric (selectable from the Workloads tile in the navigation pane).

Core building blocks exposed on the DE homepage:
- **Lakehouse** — unified storage/management for structured + unstructured data over Delta Lake on OneLake.
- **Apache Spark Job Definition (SJD)** — declarative artifact that submits a batch/streaming job (input/output, transformation logic, configuration) to a Spark cluster.
- **Notebook** — interactive computing for Python/Scala/SQL/R for ingestion, prep, analysis.
- **Pipeline** — orchestrated set of activities to move and transform data end-to-end.
- **Environment** — packaged Spark compute + libraries + properties attached to notebooks/SJDs.
- **Materialized lake views** — incremental, declaratively maintained views over lakehouse tables.

Billing: Data Engineering can be used **free during the Fabric trial**; otherwise it consumes
Fabric capacity (CU). Capacity is purchased as **Fabric capacity** or **reserved capacity**.

## Lakehouse vs Warehouse — decision criteria

Both store data in **Delta on OneLake** and share the same SQL engine, but they're tuned for
different scenarios.

| Criterion | Lakehouse | Warehouse |
|---|---|---|
| Primary dev tool | Apache Spark (Python, Scala, SQL, R) | T-SQL |
| Data types | Structured + unstructured | Structured |
| Multi-table transactions | No | Yes |
| Ingestion | Notebooks, pipelines, dataflows, OneLake shortcuts | T-SQL (COPY INTO, INSERT, CTAS), pipelines |
| Best for | Data engineering, data science, medallion arch | BI reporting, dimensional modeling, SQL-first teams |
| T-SQL surface | Limited DQL, views, TVFs, **no DML**, limited DDL on the **SQL analytics endpoint** | Full DQL/DML/DDL with full transactions |
| Storage | Open Delta on OneLake | Open Delta on OneLake |

Decision tree:
- "How do you develop?" Spark → Lakehouse; T-SQL → Warehouse.
- "Need multi-table transactions?" Yes → Warehouse; No → Lakehouse.
- "Data complexity?" Unstructured + structured (or unsure) → Lakehouse; structured-only → Warehouse.

You can mix both in one workspace (land/transform in lakehouse, expose curated marts to warehouse).

### SQL analytics endpoint vs Warehouse
| Capability | SQL endpoint of Lakehouse | Warehouse |
|---|---|---|
| Read Delta tables | Yes | Yes |
| Write Delta tables | No (read-only) | Yes |
| Transaction support | None | Full |
| Use cases | Departmental BI, exploration, pairing with warehouse for medallion gold | Enterprise data warehousing, modeling |
| Note | Only **Delta** tables appear; including Delta tables reached through OneLake shortcuts in Tables/. Parquet/CSV are not visible. |

## Cross-references
- [Lakehouse overview](https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-overview)
- [Decision guide: Lakehouse vs Warehouse](https://learn.microsoft.com/en-us/fabric/fundamentals/decision-guide-lakehouse-warehouse)

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/
- https://learn.microsoft.com/en-us/fabric/data-engineering/data-engineering-overview
- https://learn.microsoft.com/en-us/fabric/fundamentals/decision-guide-lakehouse-warehouse
