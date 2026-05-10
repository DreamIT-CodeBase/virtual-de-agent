# Microsoft Fabric Data Engineering — Knowledge Base Index

Created/maintained as a **personal study + mastery** reference. Crawled from
`learn.microsoft.com/en-us/fabric/data-engineering/` and tightly-linked Fabric pages.

Last updated: 2026-04-26 (gap-closure pass)

## How this is organized
Each topical file is dense, structured, and self-contained. Source URLs are listed at
the bottom of each file. Cross-references appear inline.

## Topical files (27 total — file 26 is team-authored, others crawled from Microsoft Learn)

| File | Topic | Primary docs covered |
|---|---|---|
| 00-index.md | This file — URL inventory, status, gaps | — |
| 01-overview-and-decision.md | Workload overview; Lakehouse vs Warehouse; SQL endpoint vs Warehouse | data-engineering/, fundamentals/decision-guide-lakehouse-warehouse |
| 02-lakehouse.md | Lakehouse concept, schemas, four-part naming, sharing, OneLake roles | lakehouse-overview, lakehouse-schemas, lakehouse-sharing |
| 03-lakehouse-explorer-and-loading.md | Loading methods, Load to tables, Tables/Files, maintenance UI | load-data-lakehouse, data-management |
| 04-delta-tables-and-vorder.md | Delta defaults, V-Order, OPTIMIZE/VACUUM/ZORDER, Optimize Write, LSM | delta-optimization-and-v-order, lakehouse-table-maintenance |
| 05-onelake-shortcuts.md | Shortcut types, caching, security, limits, deletion semantics | onelake/onelake-shortcuts |
| 06-notebooks.md | Authoring, magics, security context, Resources, Copilot, modes | author-execute-notebook, notebook-public-api, notebook-utilities |
| 07-spark-runtime-and-pools.md | Runtime versions, NEE recap, starter vs custom, capacity↔vCores math, **per-runtime detail (1.2/1.3/2.0)** | runtime, runtime-1-2, runtime-1-3, runtime-2-0, spark-compute, capacity-settings |
| 08-spark-job-definitions.md | SJD lifecycle, REST API, Git integration | spark-job-definition |
| 09-environments-and-libraries.md | Environment composition, libraries, Quick vs Full, REST, **Git+deployment, airgapped notes** | environment-manage, environment-public-api, library-management, environment-git-and-deployment-pipeline |
| 10-mssparkutils.md | mssparkutils / NotebookUtils API surface | microsoft-spark-utilities |
| 11-livy-api.md | Livy session/batch/HC, scopes, env JSON, **session/statement/batch detail, states, lifecycle** | api-livy-overview, get-started-api-livy, get-started-api-livy-session, get-started-api-livy-batch |
| 12-tsql-notebooks-and-endpoint.md | T-SQL notebook authoring, monitoring, SQL endpoint detail | author-tsql-notebook |
| 13-graphql-api.md | GraphQL data layer, sources, schema evolution, MCP, **app connection auth flow** | api-graphql-overview, connect-apps-api-graphql |
| 14-vscode-extension.md | VS Code extension, local + VFS modes | setup-vs-code-extension |
| 15-monitoring-and-management.md | Monitoring Hub, Spark Advisor surface | monitor-spark-applications |
| 16-security-and-governance.md | Workspace roles, OneLake security, sensitivity, encryption | roles-workspaces, get-started-security |
| 17-git-and-deployment.md | Notebook Git format, deployment rules, auto-binding | notebook-source-control-deployment |
| 18-pipelines-and-orchestration.md | Pipeline runs, schedule, events, Notebook activity | pipeline-runs, notebook-activity |
| 19-materialized-lake-views.md | MLV concept, lifecycle, refresh, region exclusion, **Monitor Hub semantics, REST APIs** | materialized-lake-views, monitor-materialized-lake-views, materialized-lake-views-public-api |
| 20-performance-and-optimizations.md | High Concurrency, Autotune, Intelligent Cache, library best-practice, **HC notebook config detail** | high-concurrency-overview, autotune, intelligent-cache, configure-high-concurrency-session-notebooks |
| 21-spark-advisor.md | Built-in advice patterns, settings, NEE fallback alerts | spark-advisor-introduction |
| 22-pools-deep-dive.md | Starter pool sizing by SKU, custom pool sizing, NEE detail | configure-starter-pools, create-custom-spark-pools, native-execution-engine-overview |
| 23-materialized-lake-views-syntax.md | MLV Spark SQL DDL reference | materialized-lake-views/create-materialized-lake-view |
| 24-lakehouse-and-delta-default.md | Why Delta is default, supported formats, Fabric vs Synapse Spark configs | lakehouse-and-delta-tables |
| 25-diagnostic-emitter-and-mlv-medallion.md | Notes for unreachable docs (Diagnostic Emitter to LA/EH/Storage; MLV medallion tutorial; HC pipelines; mirror/shortcut transforms) | (placeholder; cross-refs only) |
| 26-team-incremental-pattern.md | **Team-authored.** Config-table watermark pattern for incremental ingest — canonical for new Bronze/Silver notebooks | (none — this repo's convention) |
| 99-glossary-and-gotchas.md | Acronyms, hard limits, anti-patterns, migration notes | (consolidated) |

## URL crawl inventory

Status: **[F]** = Fetched & extracted, **[X]** = Unreachable / no content, **[S]** = Skipped intentionally.

### data-engineering/ root
| Status | URL | Summary |
|---|---|---|
| [F] | https://learn.microsoft.com/en-us/fabric/data-engineering/ | Workload landing + TOC tree |
| [F] | https://learn.microsoft.com/en-us/fabric/data-engineering/data-engineering-overview | DE workload roles, capabilities |
| [F] | https://learn.microsoft.com/en-us/fabric/fundamentals/decision-guide-lakehouse-warehouse | Lakehouse vs Warehouse decision matrix |

### Lakehouse / OneLake
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/lakehouse-overview | Concept, layout, sharing |
| [F] | .../data-engineering/lakehouse-schemas | Schema feature, dbo, four-part naming, schema shortcuts |
| [F] | .../data-engineering/lakehouse-sharing-permissions | Sharing flow + permissions matrix |
| [F] | .../data-engineering/load-data-lakehouse | Eight load methods incl. Eventstream |
| [F] | .../data-engineering/lakehouse-explorer | UI navigation |
| [F] | .../data-engineering/lakehouse-table-maintenance | OPTIMIZE / VACUUM / Maintenance UI |
| [F] | .../data-engineering/lakehouse-and-delta-tables | Delta defaults, formats, Fabric vs Synapse configs, auto-discovery |
| [F] | .../data-engineering/delta-optimization-and-v-order | V-Order, write optimizations |
| [F] | .../onelake/onelake-shortcuts | Shortcut deep dive |
| [F] | .../onelake/security/get-started-security | OneLake security model + RBAC |

### Notebooks & T-SQL
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/author-execute-notebook | Authoring, magics, security |
| [F] | .../data-engineering/microsoft-spark-utilities | mssparkutils API |
| [F] | .../data-engineering/notebook-public-api | REST API |
| [F] | .../data-engineering/author-tsql-notebook | T-SQL notebook authoring |

### Spark Runtime / Pools / Performance
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/runtime | Runtime version matrix |
| [F] | .../data-engineering/runtime-1-2 | Runtime 1.2 EOSA detail (Spark 3.4.1, Delta 2.4) |
| [F] | .../data-engineering/runtime-1-3 | Runtime 1.3 GA detail (Spark 3.5, Delta 3.2) |
| [F] | .../data-engineering/runtime-2-0 | Runtime 2.0 Public Preview detail (Spark 4.0, Delta 4.0) |
| [F] | .../data-engineering/spark-compute | Pool concepts |
| [F] | .../data-engineering/configure-starter-pools | Starter pool defaults + SKU sizing |
| [F] | .../data-engineering/create-custom-spark-pools | Custom pool node sizes |
| [F] | .../data-engineering/native-execution-engine-overview | Velox + Gluten arch + limits |
| [F] | .../data-engineering/high-concurrency-overview | HC mode + sharing rules |
| [F] | .../data-engineering/configure-high-concurrency-session-notebooks | HC notebook configuration UI flow |
| [F] | .../data-engineering/autotune | Autotune ML tuner |
| [F] | .../data-engineering/intelligent-cache | SSD cache |
| [F] | .../data-engineering/spark-advisor-introduction | Advisor patterns |

### SJD / Environments / Libraries
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/spark-job-definition | SJD overview |
| [F] | .../data-engineering/create-and-use-environment | Environment composition |
| [F] | .../data-engineering/environment-manage-compute | Compute settings |
| [F] | .../data-engineering/library-management | Libraries, Quick vs Full |
| [F] | .../data-engineering/environment-public-api | REST CRUD |
| [F] | .../data-engineering/environment-git-and-deployment-pipeline | Git serialization, YAML, deployment pipeline caveats |

### Livy / GraphQL / VS Code
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/api-livy-overview | Livy session vs batch + scopes |
| [F] | .../data-engineering/get-started-api-livy | Livy auth + endpoint discovery + env integration |
| [F] | .../data-engineering/get-started-api-livy-session | Submit session + statements; states |
| [F] | .../data-engineering/get-started-api-livy-batch | Submit batch; states; payload pattern |
| [F] | .../data-engineering/api-graphql-overview | GraphQL Fabric API |
| [F] | .../data-engineering/connect-apps-api-graphql | App auth, scopes, MSAL React sample |
| [F] | .../data-engineering/setup-vs-code-extension | VS Code install + modes |

### Materialized Lake Views
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/materialized-lake-views/overview-materialized-lake-view | MLV concept |
| [F] | .../data-engineering/materialized-lake-views/create-materialized-lake-view | DDL reference |
| [F] | .../data-engineering/materialized-lake-views/monitor-materialized-lake-views | Monitor Hub semantics, filtering, drilldown |
| [F] | .../data-engineering/materialized-lake-views/materialized-lake-views-public-api | REST job-scheduler endpoints, schedule shapes |

### Git / Deployment / Monitoring / Security
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-engineering/notebook-source-control-deployment | Notebook Git format |
| [F] | .../data-engineering/monitor-spark-applications | Monitor Hub Spark surface |
| [F] | .../fundamentals/roles-workspaces | Workspace roles capability matrix |

### Data Factory pipelines (DE cross-refs)
| Status | URL | Summary |
|---|---|---|
| [F] | .../data-factory/pipeline-runs | Schedule, on-demand, event triggers |
| [F] | .../data-factory/notebook-activity | Notebook activity, WI, session tag |

### Unreachable in latest crawl
| Status | URL | Notes |
|---|---|---|
| [X] | .../data-engineering/api-livy-batch-job | Replaced by `get-started-api-livy-batch` (FETCHED). Original endpoint URL pattern returned no content. |
| [X] | .../data-engineering/api-livy-session-job | Replaced by `get-started-api-livy-session` (FETCHED). |
| [X] | .../data-engineering/api-livy-submit-batch | Now covered via get-started-api-livy-batch. |
| [X] | .../data-engineering/api-livy-submit-session | Now covered via get-started-api-livy-session. |
| [X] | .../data-engineering/get-started-api-livy-high-concurrency | Concept summarized in 11-livy-api.md from cross-references. |
| [X] | .../data-engineering/runtime-1-1 | No content (Runtime 1.1 EOSA / removed from current docs). |
| [X] | .../data-engineering/configure-high-concurrency-session-pipelines | No content; concept covered via 20 cross-refs and notebook HC. |
| [X] | .../data-engineering/apache-spark-diagnostic-emitter-overview | No content; tracked in file 25. |
| [X] | .../data-engineering/diagnostic-emitter-azure-event-hub | No content; tracked in file 25. |
| [X] | .../data-engineering/diagnostic-emitter-azure-storage | No content; tracked in file 25. |
| [X] | .../data-engineering/azure-log-analytics | No content; tracked in file 25. |
| [X] | .../data-engineering/api-graphql-mutations | No content; mutations summarized in 13 from overview. |
| [X] | .../data-engineering/api-graphql-monitoring | No content. |
| [X] | .../data-engineering/api-graphql-mcp-server | No content; concept noted in 13. |
| [X] | .../data-engineering/api-graphql-source-control-deployment | No content. |
| [X] | .../data-engineering/manage-libraries-limited-network | No content; concept covered in 09. |
| [X] | .../data-engineering/library-management-airgapped | No content. |
| [X] | .../data-engineering/lakehouse-mirrored-database | No content. |
| [X] | .../data-engineering/shortcut-transformations-introduction | No content. |
| [X] | .../data-engineering/resource-profile-configurations | No content. |
| [X] | .../data-engineering/materialized-lake-views/tutorial-medallion-architecture | No content; concept covered in 19/23. |
| [X] | .../data-engineering/materialized-lake-views/get-started-materialized-lake-views | No content. |
| [X] | .../data-engineering/materialized-lake-views/manage-materialized-lake-views-lineage | No content. |

## Coverage stats
- **Pages fetched and extracted**: ~50 (was ~38; +12 in this pass)
- **Pages unreachable in latest crawl**: 23 tracked (most are concept-covered via parent/related pages)
- **Topical files written**: 26 (was 24; +2 new files)

## Known gaps (remaining)
- **Spark Diagnostic Emitter** detail pages (Log Analytics, Event Hub, Storage) — destination
  pages return no content; concept inventory captured in file 25.
- **High concurrency in pipelines** — dedicated config page returned no content; notebook HC
  documented in file 20.
- **MLV medallion tutorial** + **get-started MLV** + **manage-MLV-lineage** — pages return no
  content; conceptually covered in files 19/23.
- **GraphQL deep pages** — mutations, monitoring, MCP server, source-control return no content;
  partial coverage in file 13 from overview + connect-apps.
- **Resource profiles / Custom Live Pools** — referenced from Runtime 2.0 page; dedicated
  config page returned no content.
- **Limited-network library management** — page returned no content; conceptual coverage in 09.
- **Mirroring / shortcut transformations** in lakehouse — pages returned no content.
- **Per-region availability matrix** — not crawled.
- **Runtime 1.1** — removed/EOSA; not currently listed in matrix.

## Final report
Pages crawled: ~50 successfully fetched in cumulative passes (23 tracked unreachable URLs).
Files in `/mnt/workspace/.memories/fabric-data-engineering/`:
00-index, 01..23 (existing), **24-lakehouse-and-delta-default**,
**25-diagnostic-emitter-and-mlv-medallion**, 99-glossary-and-gotchas. Files 07, 09, 11, 13,
19, 20 received gap-closure appendices in this pass.
