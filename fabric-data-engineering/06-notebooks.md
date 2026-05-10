# Fabric Notebooks — Authoring, Execution, Lakehouse Integration, Copilot

## Concept
A Fabric **notebook** is the primary code item for Apache Spark and ML in Fabric. Web-based,
interactive, supports rich visualizations and Markdown.

## Security context for execution
| Trigger | Identity used |
|---|---|
| Interactive (UI / REST) | The current user |
| Pipeline activity (Notebook activity) | **Last modified user of the pipeline** (NOT the pipeline owner or notebook owner) |
| Scheduler | The user who **created or last updated** the schedule |

Implications:
- Whoever last edits a pipeline owns the security context for downstream notebook runs.
- T-SQL endpoints **don't support service principals** — must use a user principal.
- Items REST API + Job Scheduler API both support **service principal** auth for unattended/CI/CD.

Best practices:
- Review version history before manually running someone else's notebook.
- Verify last-modifier identity before trusting the notebook in a pipeline.
- Use workspace stages: dev / test / prod; restrict prod to trusted users.

## Languages
| Magic | Language |
|---|---|
| `%%pyspark` | Python (PySpark) |
| `%%spark` | Scala |
| `%%sql` | Spark SQL |
| `%%sparkr` | R |
| `%%html` | HTML cell |

Pipeline notebook activity supports a constrained set: `%%pyspark`, `%%spark`, `%%csharp`,
`%%sql`, `%%configure`.

T-SQL Notebooks: separate authoring mode for T-SQL execution (see file 12).

## Cells, IntelliSense, Pylance, Snippets
- Cell types: code / markdown.
- Multi-language via magics; primary language picker in command bar.
- Monaco editor → IntelliSense (per-language maturity table — PySpark/Python/Scala/Spark
  SQL/SparkR/T-SQL all supported with varying coverage). Active Spark session required.
- **Pylance** for richer Python: smart completions, lambda support, parameter suggestions,
  hover info, docstring rendering, error highlighting.
- Code snippets via IntelliSense when typing `Snippet` or keywords like `read`.
- Drag-drop from Lakehouse explorer → generates code cell to load file/table.
- Drag-drop image into markdown cell from browser/local.

## Cell operations
- Insert (A above / B below in command mode), delete (D,D), move, undo/redo (≤10 ops, Z / Shift+Z).
- Merge with previous/next cell, split at cursor.
- Hide/Show input or output, lock/freeze cell (read-only / not runnable).
- Markdown folding (group cells under a heading).
- Outline / Table of Contents (sidebar).
- Find/Replace.
- Full-size mode on a cell.

## Running cells
- Per-cell: hover Run, `Ctrl+Enter`, `Shift+Enter` (run + next), `Alt+Enter` (run + new cell).
- Run all / Run cells above / Run cells below.
- Cancel all (cancels running + queued).
- **Stop session** ends current Spark session.
- **Inline Spark job indicator** shows progress, links to Spark UI, cell-level real-time log,
  Diagnostics. Copilot can use runtime info.

### Reference run
- `%run <notebook name>` — runs another notebook in same workspace; injects all defined variables.
  - Supports up to 4 typed parameters: int, float, bool, string.
  - Nested calls allowed (depth ≤ 5; deeper raises exception).
  - No variable replacement.
- `%run [-b/--builtin -c/--current] <script.py|.sql> [vars]` — runs Python/SQL **scripts** stored
  in built-in resources.
  - `-b/--builtin` → script lives in built-in resources.
  - `-c/--current` → always use current notebook's resources (even when this notebook is
    referenced by another).
- Programmatic: `notebookutils.notebook.run("name", timeoutSeconds, paramsDict, workspaceId?)`.
  Cross-workspace run requires runtime ≥ 1.2.
- Parallel/DAG execution: `notebookutils.notebook.runMultiple(DAG, options)` (preview) — see
  file 10 (NotebookUtils).

## Variable explorer
- View variables for **PySpark only**; columns: name, type, length, value.
- Toggle from View ribbon.

## Sessions
- Bottom-left status indicator → see current session, reset timeout (minutes/hours).
- Idle session timeout configurable; admin-level config also possible (Spark `%%configure`,
  workspace settings — see file 07).
- Activity-based timeout (ABT) at the M365 tenant level can sign users out on inactive devices
  even while a notebook is still running. Use **Keep Me Signed In** during sign-in to
  deactivate idle timeout for that session, or have tenant admin extend the idle session
  timeout policy (Org Settings → Security & Privacy).

## Lakehouse integration
- Lakehouse explorer pane within the notebook lets you add multiple lakehouses.
- **Default lakehouse** (pinned) → mounted at the runtime working dir; can use **relative
  paths** (`Files/...`, `Tables/...`).
- Restart session after pinning a new default or renaming the default.
- Right-click a file (csv/parquet/txt/jpg/png/…) → generate Spark or Pandas load code in a new cell.
- Schema-enabled lakehouses: drag-and-drop tables produce schema-qualified code.

## Notebook resources (file system in notebook)
Two roots:
- **Built-in resources** (per-notebook, system-defined) — for code modules, semantic models,
  small images, etc.
- **Environment resources** (shared via attached Environment).

Limits:
- Max storage per folder: **500 MB**.
- Max file size: **100 MB**.
- Max items per folder: **100**.

Access:
- Common ops (create/delete/upload/download/drag-drop/rename/duplicate/search) via UI.
- Relative paths e.g. `builtin/YourData.txt`. Use `notebookutils.nbResPath` for full path.
- Move validated data to lakehouse via "Write to lakehouse" option.
- For env resources, mounted under `/env`.

Caveats:
- **Resources files and inline `%pip install` / `install.packages()` are session-scoped** and
  not affected by Quick or Full publishing modes.
- **Relative paths don't work in High Concurrency sessions.**

### File editor
- Edit small files (CSV, TXT, HTML, YML, PY, SQL, …) inline.
- File size limit **1 MB**; `.xlsx` and `.parquet` cannot be viewed/edited.
- Manual save (`Ctrl+S`); no autosave for the file editor.

## Saving / autosave
- Autosave by default. Switch to Manual via Edit → Save options → Manual; then `Save` or `Ctrl+S`.
- Save a copy: clones to current or another workspace.

## Collaboration
- Real-time co-editing: profiles, cursors, selections, edit traces shown.
- Cell-level comments + tagging users (email notification) — re-edits within 1 hour suppress
  duplicate emails to same recipient.
- Sharing permissions: **View / Edit / Run** plus base lakehouse-style read/share controls.

## Notebook modes
| Mode | Required permissions |
|---|---|
| Develop | Read + Execute + Write |
| Run only | Read + Execute |
| Edit | Read + Write (no run) |
| View | Read |

Permissions are set at workspace or notebook level and limit available modes.

## Version history (preview)
- Manual checkpoints at development milestones.
- System checkpoints every 5 minutes based on edit interval.
- Checkpoints labeled by source: direct edit / Git sync / deployment pipeline / VS Code publish.
- Diff view per checkpoint, restore, save-as-copy.
- Caveats: when collaborators are co-editing and one restores, the live notebook may not
  immediately recover until you click "View changes" and pick the saved version. **System
  checkpoints expire after 1 year.**

## Copilot in notebooks
- Workspace-aware (lakehouse schemas, tables, files, notebook structure, runtime state) without
  needing a started Spark session.
- **Inline code completion (preview)** — Python only; uses prior cells + lakehouse schemas as
  context. **Consumes more capacity units when enabled.**
  - Limitations: subset of schemas used when many tables/columns; dynamically created tables
    via Spark not recognized in real time.
- Notebook-wide actions: multi-step generation, refactoring, summarization, validation.
- Performance insights via `/optimize` command (data size, joins, shuffles).
- **Fix with Copilot** appears below failed cells: error summary, root cause, fixes; auto-apply
  with approval diff. `/fix` slash command also available.

## Secret redaction
- Cell output containing secrets is replaced with `[REDACTED]`. Applies to Python, Scala, R.

## Cell output security
- OneLake data access roles can scope read access. Note: **security applies during query
  execution only** — cached query results in cells are visible to anyone who can view the
  notebook, even if they can't run the query themselves.

## Export / Import
- Export to standard notebook formats.
- Import `.ipynb`, `.py`, `.scala`, `.sql` from the workspace toolbar.

## Public APIs (notebook automation)
- **Items REST API** — CRUD on notebooks (create, get, update, delete).
- **Job Scheduler API** — on-demand run with parameterization, session config (vCores, Spark
  settings), env/runtime/lakehouse selection, monitor/cancel, exit values for downstream
  signaling. Service-principal compatible (except features like T-SQL endpoint that need a user).

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/how-to-use-notebook
- https://learn.microsoft.com/en-us/fabric/data-engineering/author-execute-notebook
- https://learn.microsoft.com/en-us/fabric/data-engineering/microsoft-spark-utilities
