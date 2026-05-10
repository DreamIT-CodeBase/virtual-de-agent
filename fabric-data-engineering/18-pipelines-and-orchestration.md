# Pipelines & Orchestration for Data Engineering

## Pipeline runs — three trigger modes
| Mode | Trigger | Notes |
|---|---|---|
| **On-demand** | "Run" button (or Schedule → Run now) | Save changes first |
| **Scheduled** | Cron-like config | Up to **20 schedules per pipeline** |
| **Event-based** | Eventstream + Data Activator | OneLake / Blob events |

## Schedule configuration
Required when scheduling:
- Schedule type
- Frequency
- **Start AND end date** (no open-ended schedule — set far-future like `01/01/2099` to keep alive)
- Time zone

### Fixed schedule
Standard date+frequency setup.

### Interval-based schedule (preview)
- Configurable, fixed, **non-overlapping** intervals.
- Adds **`Window start time` / `Window end time`** trigger parameters (usable in expressions).
- **Cannot enable / disable / edit** an interval-based schedule — must delete and re-create.
- **No time-slice monitoring or backfill** yet.

### Failure notifications
- Per pipeline; emails on failure for **scheduled** runs.
- **Not sent for on-demand runs**.
- Configure under **Schedule → Failure notifications**.

## Event-based triggers
- Built on **Eventstreams** + **Data Activator** alerts.
- Source events:
  - **OneLake** events
  - Azure Blob events (familiar to ADF migrants)
  - Job events / workspace events
- Filterable by `Subject` field (folder name, file name, type, container).

Event payload top-level:
| Property | Example |
|---|---|
| `source` | `/subscriptions/.../storageAccounts/<sa>` |
| `subject` | `/blobServices/default/containers/.../blobs/new-file.txt` |
| `type` | `Microsoft.Storage.BlobCreated` |
| `time` | UTC timestamp |
| `id` | UUID |
| `data` | object |
| `specversion` | `1.0` |

Triggers are stored as **Reflex** items in the workspace.

### Trigger parameters in expressions
- `@pipeline()?.TriggerEvent?.FileName`
- `@pipeline()?.TriggerEvent?.FolderPath`
- `?` handles NULLs during manual testing where no event arrived.

## Notebook activity (most relevant for DE)

### Configuration
- Activities pane → **Notebook** → drag onto canvas.
- General tab → standard activity settings.
- Settings tab:
  - **Connection** (auth method) — user identity, service principal, or **Workspace Identity (WI)**.
  - **Notebook** dropdown — pick from current/foreign workspace.
  - **Parameters** — passed to the notebook's parameter cell.
  - **Session tag** — reuse existing Spark sessions across notebook activities (requires **HC mode** turned on for the workspace).

### Workspace Identity flow
1. Enable **WI** in workspace.
2. Tenant setting **"Service principals can call Fabric public APIs"** must be enabled.
3. Grant the WI access to the **pipeline workspace** (Contributor sufficient).
4. If the notebook lives elsewhere, also grant WI Contributor on the **notebook's workspace**.

### Known issues
- Service principal running a notebook with **Semantic Link** code is functionally limited (only subset of semlink features). For full features, manually authenticate semlink with SP.

## Other DE-relevant activities (recap)
| Activity | Use |
|---|---|
| Copy data | Bulk ingest to Lakehouse / Warehouse |
| Notebook | Trigger Spark / T-SQL notebook with params |
| Spark Job Definition | Run a packaged Spark job |
| Stored procedure | Invoke Warehouse SP |
| Lookup | Read row(s) for control flow |
| ForEach / If / Switch | Control flow constructs |

## Monitoring
- Output tab on canvas → activity-level status + duration.
- Workspace **Monitor Hub** → pipeline runs (Activity Run / Pipeline Run views).
- Activity-level **Spark UI** link from notebook activity output.

## REST API
Pipelines have full REST surface for create / run / list / cancel — see Data Factory REST docs.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-factory/pipeline-runs
- https://learn.microsoft.com/en-us/fabric/data-factory/notebook-activity
