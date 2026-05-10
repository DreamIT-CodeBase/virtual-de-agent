# Fabric Livy API — Submit Spark Jobs Without Notebooks/SJDs

## What it is
The **Fabric Livy API** lets external clients submit Spark code to Fabric Spark compute
**associated with a Lakehouse**, without needing to create Notebook or Spark Job Definition
artifacts. Storage flow: jobs run with the Lakehouse as default file system → easy OneLake access.

## Job types
| Type | Description | Best for |
|---|---|---|
| **Session jobs** | Long-lived Spark session; submit multiple statements; session ends after **20 min idle** or explicit termination | Interactive, stateful workloads |
| **Batch jobs** | One-shot Spark application; new session per job | Stateless production tasks |
| **High-concurrency (HC) sessions** | Multiple isolated REPL execution contexts inside a shared underlying Livy session | Parallel concurrent statements with predictable resource usage and lower overhead than per-request sessions |

> HC support is additive — existing Livy session/batch contracts unchanged. **HC session
> acquisition is NOT idempotent** — multiple acquire calls with the same `sessionTag` return
> different HC session IDs even when backed by the same underlying Livy session.

## Prerequisites
- Fabric Premium or Trial capacity with at least one **Lakehouse**.
- **Tenant Admin Setting** for Livy API enabled.
- A REST client (curl / VS Code + Jupyter / etc.).
- Microsoft Entra **app token** OR **Service Principal token**.

## Auth modes
| Mode | When |
|---|---|
| **Entra SPN token** (Service Principal) | Automated/background; client secret or cert |
| **Entra app token** (Delegated) | App acts on behalf of signed-in user |

For SPN: register app, create client secret (copy value once), record Application (client) ID
and Directory (tenant) ID, add SPN to workspace as **Contributor**.

For Delegated: register app, request scopes below; user must be a workspace **Contributor**.

### Required scopes
| Scope | Purpose |
|---|---|
| `Lakehouse.Execute.All` | Execute operations on Fabric lakehouses |
| `Lakehouse.Read.All` | Read lakehouse metadata |
| `Code.AccessFabric.All` | Get Fabric tokens — required for ALL Livy API operations |
| `Code.AccessStorage.All` | Get tokens for OneLake / Azure Storage — required to read/write lakehouse data |

### Optional scopes (only if your Spark code accesses the resource)
| Scope | Purpose |
|---|---|
| `Code.AccessAzureKeyvault.All` | Key Vault secrets/keys/certs |
| `Code.AccessAzureDataLake.All` | ADLS Gen1 |
| `Code.AccessAzureDataExplorer.All` | Kusto / ADX |
| `Code.AccessSQL.All` | Azure SQL |

## Endpoint discovery
Located in the Lakehouse settings panel. Pattern:
```
https://api.fabric.microsoft.com/v1/workspaces/<ws_id>/lakehouses/<lakehouse_id>/livyapi/versions/2023-12-01/
```
Append `sessions` or `batches` for each job type.

Swagger files (Livy API): JSON + YAML versions are downloadable from the docs.

## Integrate with Fabric Environments
By default, Livy sessions use the workspace **starter pool**. To target a specific environment
(custom compute + libs):

Session:
```python
create_livy_session = requests.post(livy_base_url, headers=headers, json={
    "conf": {
        "spark.fabric.environmentDetails": "{\"id\" : \"<EnvironmentID>\"}"
    }
})
```

Batch:
```python
payload_data = {
    "name": "livybatchdemo_with" + newlakehouseName,
    "file": "abfss://YourABFSPathToYourPayload.py",
    "conf": {
        "spark.targetLakehouse": "Fabric_LakehouseID",
        "spark.fabric.environmentDetails": "{\"id\" : \"<EnvironmentID>\"}"
    }
}
```
Remove `spark.fabric.environmentDetails` to use the starter pool instead.

## Monitoring
- All Livy submissions appear in the **Monitoring Hub** for debugging and history.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/api-livy-overview
- https://learn.microsoft.com/en-us/fabric/data-engineering/get-started-api-livy

---

## Session jobs — submit & statements (detailed)

### URL
```
POST {api_base}/v1/workspaces/{ws_id}/lakehouses/{lh_id}/livyapi/versions/2023-12-01/sessions
```
Default body `{}` creates a session against the workspace starter pool. Returns **202 Accepted**
with JSON containing `id` and the session URL is `{sessions_url}/{id}`.

### Session lifecycle / states
After POST, poll `GET .../sessions/{id}` and watch the `state` field. Wait until `idle` before
submitting statements.

| state | meaning |
|---|---|
| `not_started` / `starting` | Session being provisioned |
| `idle` | Ready to accept statements |
| `busy` | A statement is running |
| `shutting_down` / `dead` / `success` | Session ending or ended |

### Submit a statement
```
POST {sessions_url}/{id}/statements
Body: {"code": "...", "kind": "spark"}    # kind ∈ {spark, pyspark, sql, sparkr}
```
Returns `200 OK` with `id` (statement ID).

### Statement lifecycle
Poll `GET {sessions_url}/{id}/statements/{stmt_id}` until `state == "available"`.
Result is in `output.data["text/plain"]`. Other states: `waiting`, `running`, `cancelling`, `cancelled`, `error`.

### End a session
```
DELETE {sessions_url}/{id}     # 200 = deleted, 404 = already gone
```

### Session-mode auth note
SPN (certificate-based, `acquire_token_for_client`) and delegated user (`acquire_token_interactive` with PKCE) both supported.

---

## Batch jobs — submit & monitor (detailed)

> The Livy **batch** endpoint currently does not support Azure Service Principal auth — must use a Microsoft Entra **app/user token**.

### URL
```
POST {api_base}/v1/workspaces/{ws_id}/lakehouses/{lh_id}/livyApi/versions/2023-12-01/batches
```

### Payload
```json
{
  "name": "livy_batch_demo_<table>",
  "file": "abfss://<container>@<account>.dfs.fabric.microsoft.com/.../payload.py",
  "conf": {
    "spark.targetTable": "<custom_app_value>",
    "spark.fabric.environmentDetails": "{\"id\" : \"<EnvironmentID>\"}"   // optional
  }
}
```
The `file` MUST be the ABFS path of the Python file uploaded to Lakehouse Files. Custom keys
in `conf` are visible inside Spark via `SparkContext.getConf().get("spark.targetTable")`.

### Returns
`202 Accepted` with JSON; `id` is the batch ID. Monitor at
```
GET {batches_url}/{batch_id}
```

### Batch states
`not_started` → `starting` → `running` → terminal: `success`, `dead`, `error`, `killed`.

### Inside the payload
The submitted Python uses the standard `SparkSession.builder.getOrCreate()` pattern; access the
Lakehouse table directly (`spark.sql("SELECT ... FROM <table>")`) and write via Delta to
`Tables/<name>` paths.

### Endpoint discovery
Lakehouse Settings → Livy endpoint → "Session job connection string" and "Batch job connection
string" (two separate strings).

---

## High concurrency (HC) sessions — how it differs

HC support enables **concurrent Spark execution** by giving clients multiple independent execution contexts (REPLs) under a shared underlying Livy session.

| Mode | Statement concurrency | Resource use |
|---|---|---|
| Single session, sequential | 1 at a time | Predictable but serialized |
| Per-request session | Parallel | High overhead |
| **HC session pool** | Parallel via independent contexts | Lower overhead, isolated, reused |

Trade-off: **HC acquire is non-idempotent** — repeated `sessionTag` calls return different HC IDs even when sharing the same Livy session.

## Source URLs (added)
- https://learn.microsoft.com/en-us/fabric/data-engineering/get-started-api-livy-session
- https://learn.microsoft.com/en-us/fabric/data-engineering/get-started-api-livy-batch
