# Fabric Environments — Compute, Libraries, Resources, Publishing

## What is an Environment
A workspace **item** that defines Spark session configuration for **notebooks** and **Spark
job definitions**. Three components:
1. **Spark compute** — runtime version + pool + driver/executor sizing.
2. **Libraries** — PyPI / Conda / Maven / private repos / Azure Artifact / custom packages.
3. **Resources** — small shared files (real-time, no publish).

## When to use
- You can run notebooks/SJDs against **Workspace default** (workspace-level Spark settings)
  without an environment.
- Use environments when you need **reusable, governed defaults** across teams, version-control
  configurations, and per-workload customization (e.g., bigger driver for ML jobs, smaller for ETL).

## Workspace defaults vs Environment defaults
- Toggle: Workspace settings → Data Engineering/Science → Spark settings → Environment tab →
  **Set default environment**.
- ON: Workspace default points to a chosen environment item; **only workspace admins can
  modify** the default environment's contents.
- OFF (default): Workspace default uses raw workspace-level Spark settings.

## Item-level customization toggle
- Workspace settings → Spark settings → Pool tab → **Customize compute configurations for items**.
- ON → members/contributors can change session-level compute in environment items.
- OFF → environment Compute section is disabled and all jobs use workspace default pool.

## Configure Spark compute
On the environment item, **Compute** section. Picks:
- **Runtime** version (1.2 / 1.3 / 2.0).
- **Environment pool**: starter pool or any custom pool.
- Session-level Spark properties: **driver cores**, **driver memory**, **executor cores**,
  **executor memory** — values dependent on pool node size.
- **Spark properties** set via `spark.conf.set` are application-level and unrelated to env compute settings.

Important: runtime/compute changes don't take effect until **Save + Publish**. If a library or
property is incompatible with the new runtime, publishing fails.

## Manage libraries
Built-in libraries:
- Curated set per runtime (Python / R / Java / Scala). Cannot be modified.
- Override by adding the desired version via External repositories OR uploading custom packages.

External repositories — public:
- PyPI / Conda: type-ahead suggestion for popular libraries; otherwise type the full name +
  pick version.
- Maven: Import a `pom.xml`. **Only Spark 4.0+** and **Full mode**. Not supported with
  Outbound Access Protection — workaround: download JARs and upload as custom libs.

External repositories — private:
- pip / conda. Type name and version exactly (no type-ahead). Wrong version fails publish.

External repositories — Azure Artifact Feed:
- Project- or org-scoped feed. Fabric uses an authenticated **Data Factory connection**
  referenced by ID in a YAML file (does **not** store credentials directly).
- Connection setup: Settings → Manage connections and gateways → New → Cloud →
  **Azure Artifact Feed (Preview)**. Provide feed URL + PAT with `Packaging > Read`. Allow
  code-first artifacts. Save and copy the connection ID.
- YAML payload (replace standard `--index-url <feed-url>` with the connection ID):
  ```yaml
  dependencies:
    - pip:
      - fuzzywuzzy==0.18.0
      - wordcloud==1.9.4
      - --index-url <YOUR_CONNECTION_ID>
  ```
- Upload YAML or paste in YAML editor. Multiple feeds searched in order; PyPI/Conda are
  searched **last** automatically. Publish fails if a package isn't found.
- Constraints: **Spark 3.5 only**; not supported with Private Link or Outbound Access Protection.

External repos management:
- Filter, Update (in List view; YAML editor for connection ID changes), Delete, View
  Dependencies (public only — fetches dependency tree), Export to .yml.

Custom libraries:
- Formats: `.whl`, `.py`, `.tar.gz` (R only for tarballs), `.jar`.
- Use the Custom libraries page: Upload / Download / Delete.

## Publish modes (Quick vs Full)
| Source | Full | Quick |
|---|---|---|
| Public PyPI/Conda | Yes | Yes |
| Private pip/conda | Yes | No |
| Azure Artifact Feed | Yes | No |
| Custom .whl, .py, .tar.gz | Yes | Yes |
| Custom .jar | Yes | No |

| Mode | Behavior | Time |
|---|---|---|
| **Quick** | Skips dependency processing on publish; installs at session start | Publish ~5 s; install at session start (and only when first cell of that language runs) |
| **Full** | Resolves dependencies, validates compatibility, creates a stable snapshot | Publish 3–6 min; session startup +1–3 min |
| **Full + custom live pool** | Snapshot pre-installed on hydrated cluster | ~5 s session start |

Mode rules / limits:
- Quick mode is **notebook-only**. Not for Spark Job Definitions.
- Cannot transfer a custom library directly between modes — download → remove from current →
  upload to other.
- Installation logs are **not** in the notebook; check **Monitoring (Level 2)**.
- When both modes contain packages: Full snapshot deploys first, Quick installs on top and
  **overrides** same-named Full packages **only for the current notebook session**.
- Quick packages install when the **first** code cell of that language runs (Python on first
  Python cell, R on first R cell, etc.).

> Notebook **Resources folder** and inline `%pip install` / `%conda install` are
> session/notebook scoped and unaffected by environment publishing.

## Resources (small files in environment)
- Files placed on the **Resources** tab inside an environment.
- Mounted at `/env` in attached notebooks.
- Real-time updates — no publish step.
- Built-in resource folder limits per notebook: **500 MB total, 100 MB per file, 100 items**.

## Save vs Publish
- **Save** stages pending changes.
- **Publish** applies pending Library + Compute changes. Resource changes don't need publish.
- Publish supports cancel via the View progress banner.
- Only one Publish at a time per environment; no Library/Compute edits during Publish.

> **Private Link** caveat: first Spark job in a workspace triggers VNet provisioning (~10–15
> min). Environment publish runs as a Spark job → may incur the same first-time delay.

## Cross-workspace environments
- An env can be referenced from another workspace **if** both workspaces have the same
  capacity AND network security settings. Otherwise the session fails to start.
- Compute config from a foreign environment is **ignored** — the current workspace pool/compute
  is used; only libraries and properties carry over.

## Sharing
- Permissions on env items: **Read** (default), **Share** (reshare), **Edit**.
- When you share notebooks/SJDs, ensure recipients have at least **Read** on the attached env
  to allow successful runs.

## Delete an environment
- Permanent. Can't be undone.
- If env is workspace default, change the default first.
- Notebooks/SJDs attached to it must be reattached to another env or workspace settings.
- REST API:
  ```
  DELETE https://api.fabric.microsoft.com/v1/workspaces/{workspaceId}/environments/{environmentId}
  ```
  Required scope: `Environment.ReadWrite.All` or `Item.ReadWrite.All`.

## Limited-network considerations
- Workspaces with Outbound Access Protection / Managed VNets / Private Link block public
  repositories (PyPI, Conda).
- Workarounds: upload required artifacts as custom libs, or use a private repo accessible from
  inside the network.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/create-and-use-environment
- https://learn.microsoft.com/en-us/fabric/data-engineering/environment-manage-library
- https://learn.microsoft.com/en-us/fabric/data-engineering/environment-manage-compute

---

## Git integration & deployment pipelines for Environments

When you connect a workspace to Git, environments get serialized into files for version control and code review. Without Git, env settings live only in the Fabric service.

### What gets serialized
- **Libraries** (PublicLibraries, CustomLibraries subfolders).
- **Spark compute** settings (including Spark runtime).
- **Other environment components are NOT in Git** at this time.

### Repo layout
Item root contains:
```
Libraries/
  PublicLibraries/<environment.yml>       (YAML representation)
  CustomLibraries/<files>                 (raw .whl, .py, .tar.gz, .jar)
Setting/...
```

### YAML for public libs
- Public libraries → YAML representation (file MUST be named `environment.yml` to be recognized).
- Specify a library from PyPI/Conda with: exact version, version range, or no version
  (system finds compatible version).
- **Delete the YAML to clear all public libraries.**
- Custom libs are added/deleted by directly modifying files in CustomLibraries.
- BYO YAML: rename to `environment.yml` for system to pick up.

### Spark compute YAML
- Compute section also serialized as YAML — switch attached pool, Spark properties, runtime.
- **Custom pool references**: pool IDs are workspace-scoped. When syncing across workspaces, the
  `instance_pool_id` does NOT resolve. Edit the synced file to point to a valid pool in the
  destination, or remove the property to revert to starter pool. Use **List Workspace Custom
  Pools** / **Create Workspace Custom Pool** APIs to get/create pools.

### Sync semantics
- Git → environment **staging state** (changes don't take effect until Publish).
- Always **Publish** after syncing.
- Use the **Environment Publish API** for code-first workflows.

### Limits
- **Commit size: 150 MB max** — custom libraries larger than 150 MB cannot be committed via Git.

### Connection setup (Azure DevOps)
- Workspace settings → Source control. Workspace admin only.
- See "Manage a workspace with Git".

### Deployment pipelines for environments
- Environment items can be included in deployment pipelines (dev → test → prod).
- Selecting Deploy with the environment selected → deploys all env contents to destination
  workspace; **published state is preserved** so destination doesn't require an extra publish.
- **CAVEAT**: custom pools are NOT supported in deployment pipelines. If env uses a custom pool,
  Compute section in the destination is set to defaults. The pipeline keeps showing a diff even
  after a successful deployment.

## Public library install (recap from page nav)
Use the env Libraries section or YAML; PyPI/Conda type-ahead OR free-form name + version. See
above for Maven (R2.0/Spark 4 + Full mode) and Azure Artifact Feed (Spark 3.5 + connection ID)
specifics — already detailed in the External repositories section.

## Custom library upload (recap)
Whl, .py, .tar.gz, .jar via Custom libraries page. For Quick mode notebooks, only `.whl`,
`.py`, and Python `.tar.gz` are supported (NO `.jar`).

## Limited-network / airgapped (referenced docs page)
- Workspaces with **Outbound Access Protection / Managed VNet / Private Link** block public
  PyPI / Conda. Upload required artifacts as **custom libs** or use a private feed accessible
  inside the secured network.
- Maven repos and Azure Artifact Feed are not supported with Outbound Access Protection in this
  release.
- See: `manage-libraries-limited-network` (this docs page returned no content during the most
  recent crawl — see 00-index Unreachable section).

## Source URLs (added)
- https://learn.microsoft.com/en-us/fabric/data-engineering/environment-git-and-deployment-pipeline
