# Spark Diagnostic Emitter & MLV Medallion (notes)

This file captures items that are referenced from the Fabric DE docs left-nav but for which the
detail pages returned **no content** in the most recent automated crawl. Information here is
limited to what is corroborated in the parent overview pages (see Source URLs).

## Spark Diagnostic Emitter (gap)

Fabric Spark applications can emit **structured diagnostic events** to one of three external
destinations. The detail pages exposing each emitter's exact config did not return content
during the most recent crawl.

### Destinations referenced from the DE docs
- **Azure Log Analytics** — query logs/metrics with Kusto in a centralized Log Analytics
  workspace. Useful for cross-application observability and alerting.
- **Azure Event Hub** — stream Spark events to a Kafka-compatible Event Hub for real-time
  pipelines.
- **Azure Storage** (Blob/ADLS Gen2) — append diagnostic events to long-term cold storage for
  audit and replay.

### Configuration shape (from cross-references)
- Configure at the **Environment** level via Spark properties (`spark.fabric.diagnostic.*`).
- Emitter activates per Spark session bound to the environment.
- Events typically include driver/executor logs, structured event timeline (job/stage/task),
  and Spark metrics (where supported).

### Where to look
- `apache-spark-diagnostic-emitter-overview` (page returned no content in latest crawl —
  see 00-index Unreachable).
- `diagnostic-emitter-azure-event-hub` (page returned no content).
- `diagnostic-emitter-azure-storage` (page returned no content).
- `azure-log-analytics` (page returned no content).

> Action: re-crawl these URLs in a future pass; Microsoft may have moved the pages or they may
> require fresh path discovery from the TOC.

## Materialized Lake Views — Medallion tutorial pointer

The medallion-architecture tutorial page also returned no content in the latest crawl. Concept
already covered in `19-materialized-lake-views.md`:
- MLV chains are dependency-aware → bronze → silver → gold runs in dependency order
  automatically.
- Use `CONSTRAINT ... ON MISMATCH DROP` for silver-layer cleansing.
- Schedule refresh via the public REST API (one active schedule per lineage, see file 19).

URL for re-crawl:
- https://learn.microsoft.com/en-us/fabric/data-engineering/materialized-lake-views/tutorial-medallion-architecture

## High Concurrency for pipelines (gap)

Notebook HC is fully covered in file 20. The pipelines-specific configuration page
(`configure-high-concurrency-session-pipelines`) did not return content. Cross-references confirm:
- HC mode applies to **notebook activities inside pipelines**.
- Use **session tags** on the activity to group activities into a shared HC session.
- Billing concentrates on the initiating notebook activity (file 20 already documents this).

## Connectors / ingestion gap

Pages searched but returning no content:
- `lakehouse-mirrored-database` — Lakehouse-side documentation of mirroring.
- `shortcut-transformations-introduction` — shortcut-driven transformations.
- `library-management-airgapped` and `manage-libraries-limited-network` — limited-network library mgmt.

Concept already covered indirectly:
- Mirroring → see Fabric Mirroring docs (out of /data-engineering/ scope).
- Shortcuts → file 05 (`onelake-shortcuts`).
- Limited-network env behavior → file 09 closing section.

## Source URLs (referenced)
- https://learn.microsoft.com/en-us/fabric/data-engineering/runtime  (mentions NEE + Diagnostic Emitter context)
- https://learn.microsoft.com/en-us/fabric/data-engineering/configure-high-concurrency-session-notebooks (cross-link to pipelines variant)
