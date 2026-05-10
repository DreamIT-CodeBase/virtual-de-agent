# Git Integration & Deployment Pipelines for Notebooks (and DE Items)

## Concept
Fabric items integrate with **Azure DevOps Git** (and deployment pipelines) so you can:
- Version control notebook + environment + lakehouse + SJD changes.
- Use branches/PRs.
- Promote across Dev / Test / Production via deployment pipelines.

## Setup
1. Workspace settings → connect to Git repository (see "Get started with Git integration").
2. Items appear in the **Source control** panel after connection.
3. Commit notebook (and dependencies — environments) to repo. After commit, see folder
   structure in repo.
4. Create deployment rules **only on the target stage** (Test / Production), **not on Development**.
5. To create deployment rules you must be **the item owner**.

## Notebook representation in Git
A notebook item is **not** stored as `.ipynb`. Instead Fabric writes it as source files for
diff-friendly review:

```
.
├── Notebook_1.Notebook/
│   ├── Resources/                 (Optional)
│   │   └── builtin/
│   │       ├── large_dataset.parquet
│   │       └── model_output.parquet
│   ├── .platform
│   ├── fs-settings.json           (Optional — Fabric-managed; do not edit)
│   ├── notebook-content.py        (or .sql for T-SQL)
│   └── notebook-settings.json     (Optional — Fabric-managed; do not edit)
└── Readme.md
```
- `notebook-content.<ext>` keeps metadata (default lakehouse, attached environment), markdown,
  and code as **separate sections** that Fabric reconstructs on sync.
- **Cell output is NOT included** in Git.
- File extension follows the primary language (Python → `.py`, T-SQL → `.sql`).

## Dependencies (auto-binding)
- Fabric stores **logical identifiers** (not physical IDs) for attached resources. Git diffs
  may show the physical→logical ID transition even when code didn't change.
- Recommendation: **keep notebooks and their environments in the same workspace**, version
  both, so Fabric can rebind on sync.
- After cross-workspace sync, the default lakehouse ID stays in metadata; you may need to
  manually rebind to the new lakehouse.

## Notebook Git settings (in-portal)
| Setting | Effect |
|---|---|
| **Lakehouse Auto-Binding** | Fabric resolves the right default lakehouse when syncing across workspaces. Creates `notebook-settings.json` (Fabric-managed). |
| **Notebook Resources Folder support** | Optionally include built-in Resources/ files in commits. Off by default. |

> **Do NOT manually edit `notebook-settings.json` or `fs-settings.json`** in the Git repo.
> Manage them through the notebook settings page.

## Resources Folder + Git
- Built-in resources can be committed (off by default).
- Commit limit: **50 MB**. Use `.gitignore` to exclude large/temp files. **Only the
  `.gitignore` in the built-in resource root** takes effect.
- Configured rules are saved by Fabric to `fs-settings.json`.
- **Environment Resources folder** is **not yet supported** in Git nor in deployment pipelines/public APIs.

## Deployment pipelines
Use to promote notebooks across **Development → Test → Production** stages.

Flow:
1. Open or create a deployment pipeline (Get started with deployment pipelines).
2. Assign workspaces to stages.
3. Compare items between stages — badge shows changed-item count.
4. Click **Deploy** → review → optionally enable "Continue deployment if one or more items fail".
5. (Optional) Create **deployment rules** on target stage:
   - **Default lakehouse** rule per notebook:
     - **Same with source lakehouse** — keep
     - **N/A** — no default
     - **Other** — replace with target lakehouse (provide Lakehouse ID, name, workspace ID).
       *Lakehouse ID is required* (get from item URL).
6. Monitor in **Deployment history**.

Rules vs auto-binding: **Deployment rules take priority** over auto-binding when configured.

Auto-binding default behavior on deploy:
- Default lakehouse and attached environment can be auto-rebound to corresponding items in the
  target workspace (when dependencies are in same workspace as source notebook).

Known issues:
- **Frozen cell status is not preserved** during deployment.

## Public APIs for notebook lifecycle
- Items REST API: CRUD on notebooks.
- Job Scheduler API: on-demand runs with parameters / env / runtime / lakehouse selection;
  monitor + cancel; service principal supported.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/notebook-source-control-deployment
