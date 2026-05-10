# MSSparkUtils / NotebookUtils

> NotebookUtils is the renamed successor to MSSparkUtils. Existing `mssparkutils` code remains
> backward compatible, but `mssparkutils` namespace will be retired. **Migrate to
> `notebookutils`** for ongoing support and new features. Available in PySpark, Scala, SparkR,
> and Fabric pipelines. Designed for Spark 3.4 (Runtime v1.2) and above.

## Import
```python
from notebookutils import mssparkutils  # Python (legacy alias still works)
# or
import notebookutils
```

## File system utilities (`mssparkutils.fs` / `notebookutils.fs`)
| Method | Purpose |
|---|---|
| `cp(from, to, recurse=False)` | Copy file/dir, possibly across file systems |
| `mv(from, to, recurse=False)` | Move file/dir (mv has 4-arg overload to overwrite) |
| `ls(dir)` | List directory |
| `mkdirs(dir)` | Create dir + parents |
| `put(file, contents, overwrite=False)` | Write UTF-8 string |
| `head(file, maxBytes=102400)` | Read first N bytes |
| `append(file, content, createFileIfNotExists)` | Append to file |
| `rm(dir, recurse=False)` | Remove file/dir |
| `exists(file)` | Existence check |
| `mount(source, mountPoint, extraConfigs)` | Mount remote storage |
| `unmount(mountPoint)` | Unmount |
| `mounts()` | List mounts |
| `getMountPath(mountPoint, scope='')` | Resolve local path |
| `fastcp(from, to, recurse=False)` | Performant copy for large data |

Use `mssparkutils.fs.help("methodName")` for per-method docs.

### Path semantics in Fabric lakehouse
| Storage | Relative path (HDFS root) | Absolute ABFS | Local FS (driver node) |
|---|---|---|---|
| Default lakehouse | Yes — `Files/<dir>` or `Tables/<dir>` | Yes | Yes (driver only) |
| Non-default lakehouse | Not supported | Yes | Yes (driver only) |

```python
mssparkutils.fs.ls("Files/tmp")  # default lakehouse
mssparkutils.fs.ls("abfss://<container>@<account>.dfs.core.windows.net/<path>")
mssparkutils.fs.ls("file:/tmp")  # driver local
```

### File properties
```python
files = mssparkutils.fs.ls('path')
for f in files:
    print(f.name, f.isDir, f.isFile, f.path, f.size)
```

### Append safety
When using `append` in a loop on the same file, **insert a 0.5–1 s sleep** between writes
because the internal flush is async.

## Notebook utilities (`mssparkutils.notebook` / `notebookutils.notebook`)
> Notebook utilities are NOT applicable in Spark Job Definitions.

```python
mssparkutils.notebook.help()
# exit(value: String)
# run(path: String, timeoutSeconds: int, arguments: Map): String
```

### `run` — single notebook reference
```python
mssparkutils.notebook.run("Sample1", 90, {"input": 20})
# Cross-workspace (runtime ≥ 1.2):
mssparkutils.notebook.run("Sample1", 90, {"input": 20}, "fe0a6e2a-a909-4aa3-a698-0a651de790aa")
```
- Snapshot link in cell output for debugging the reference run.
- Notebook resources: in the referenced notebook, use `mssparkutils.nbResPath` so the path is
  identical to interactive runs.

### `runMultiple` — parallel / DAG (preview)
```python
mssparkutils.notebook.runMultiple(["NotebookSimple", "NotebookSimple2"])

DAG = {
  "activities": [
    {"name": "A", "path": "NotebookSimple", "timeoutPerCellInSeconds": 90,
     "args": {"p1": "x", "p2": 100}},
    {"name": "B", "path": "NotebookSimple2", "timeoutPerCellInSeconds": 120,
     "args": {"p1": "y", "p2": 200}},
    {"name": "B2", "path": "NotebookSimple2", "timeoutPerCellInSeconds": 120,
     "args": {"p1": "z", "p2": 300},
     "retry": 1, "retryIntervalInSeconds": 10,
     "dependencies": ["A"]}
  ],
  "timeoutInSeconds": 43200,         # default 12 h DAG timeout
  "concurrency": 50                  # default 50, capped by driver cores
}
mssparkutils.notebook.runMultiple(DAG, {"displayDAGViaGraphviz": False})
```
Behavior:
- Each child notebook runs on its own REPL → consumes 1 driver core.
- Concurrency cap = number of driver cores (e.g., Medium node driver = 8 cores → max 8 concurrent).
- Default DAG timeout 12 h; default per-cell timeout 90 s.
- Sessions/compute shared across children.
- **Pitfall**: high concurrency increases driver/executor contention, OOM risk, and per-job
  latency due to REPL init overhead. For very short jobs, prefer combining into fewer notebooks.
- Children's code is not multi-threaded on executors.

### `exit` — return value & flow control
```python
mssparkutils.notebook.exit("value string")
```
- Interactive: throws `NotebookExit Exception`, skips remaining cells, **keeps Spark session alive**.
- Pipeline: returns exit value to pipeline activity, completes the run, **stops the Spark session**.
- **Do not wrap `exit()` in try/except** — exception must propagate so pipeline can read the value.
- In a referenced notebook (`run`), `exit` stops only the referenced notebook; caller continues.

## Credentials utilities (`mssparkutils.credentials`)
```python
mssparkutils.credentials.help()
# getToken(audience, name): AAD token for an audience
# getSecret(keyvault_endpoint, secret_name)
```

Built-in audience keys:
| Key | Resource |
|---|---|
| `storage` | Storage |
| `pbi` | Power BI |
| `keyvault` | Azure Key Vault |
| `kusto` | Synapse RTA / KQL DB |

```python
token = mssparkutils.credentials.getToken("keyvault")
secret = mssparkutils.credentials.getSecret("https://<vault>.vault.azure.net/", "secretName")
```

## File mount / unmount
- Attaches ADLS Gen2 (or Blob) to **all worker nodes + driver** at a local mount path.
- Two trigger-mount auth methods: **accountKey** or **sastoken** — store both in Key Vault.

```python
accountKey = mssparkutils.credentials.getSecret("<vaultURI>", "<secretName>")
mssparkutils.fs.mount(
    "abfss://mycontainer@<account>.dfs.core.windows.net",
    "/test",
    {"accountKey": accountKey}
)

# SAS:
sasToken = mssparkutils.credentials.getSecret("<vaultURI>", "<secretName>")
mssparkutils.fs.mount(
    "abfss://mycontainer@<account>.dfs.core.windows.net",
    "/test",
    {"sasToken": sasToken}
)
```

Mount parameters:
- `fileCacheTimeout` — blob cache TTL in driver/worker temp folders, default **120 s**. During
  TTL, blobfuse skips freshness checks. Increase/decrease per workload.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/microsoft-spark-utilities
