# Monitoring & Management — Spark Jobs, Apps, Advisor

## Where to monitor
- **Monitoring Hub** — central place; from left nav → Monitor.
- **Recent runs** panel on a notebook / SJD context menu.
- **Notifications** (bell) for immediate run status (table maintenance, etc.).

## Spark application detail page
Tabs and panels:

### Jobs tab
Lists job runs of the Spark application. Columns:
- Job ID, Description, Status, Stages, Tasks, Duration, Processed data, Data read, Data written, Code snippet.

Interactions:
- Expand/collapse details by Job ID.
- Click Job description → Spark UI job/stage page.
- Click Code snippet → view + copy associated code.
- Filter by **Notebook** when in **high-concurrency** Spark sessions.

### Resources tab
- Executor usage graph in near real time → shows allocation/utilization of executors.

### Summary panel (top-right Properties icon)
- Application metadata, identifiers, owner, environment, etc.

### Logs tab
- Full logs for **Livy / Prelaunch / Driver** processes (left panel selector).
- Search by keyword; filter by status / Notebook / Lakehouse (HC sessions).
- Download logs locally.
- Logs may be unavailable if job is queued or cluster creation failed.

### Data tab
- Input/output file metadata (name, format, size, source, path); copy/download/properties.

### Item snapshots tab
- Snapshots captured at submit/run time:
  - Notebook code + parameters at execution.
  - SJD settings + parameters at submission.
  - If pipeline-triggered: linked pipeline + Spark activity.
- Hierarchical browse, More actions menu, breadcrumbs.

### Diagnostics panel
- Real-time recommendations and error analysis from **Spark Advisor**.

## Notebook contextual monitoring
- Inline Spark job indicator: progress bar, task count → parallelism insight.
- Drill into Spark UI per job/stage.
- Cell-level real-time log next to indicator; Diagnostics suggestions in-line.
- More actions → Spark application details page or Spark web UI.

## Apache Spark Advisor
- Built-in patterns for:
  - Common mistakes / anti-patterns.
  - Failure analysis and root-cause hints.
  - Real-time alerts when **Native Execution Engine** falls back to JVM Spark.
- Surfaces in the Diagnostics panel during/after execution.

## Job run conditional outputs
- `mssparkutils.notebook.exit("value")` — pipeline activities can read this to drive
  downstream conditional logic.
- Job Scheduler API also returns the exit value to external schedulers.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/spark-detail-monitoring
