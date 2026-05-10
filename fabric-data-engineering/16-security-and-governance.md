# Security & Governance for Data Engineering

## Two-plane model
| Plane | Governs |
|---|---|
| **Control plane** | What actions a user can take (create / manage / share items). |
| **Data plane** | What data a user can read / write. |

Control plane permissions often imply data plane defaults but can be tightened by **OneLake security roles**.

## Security hierarchy
```
OneLake (tenant)
└── Workspace          ← workspace roles
    └── Item           ← item permissions (Read / ReadData / ReadAll)
        └── Folders    ← OneLake security roles (RLS / CLS)
```

## Workspace roles (Admin / Member / Contributor / Viewer)

| Capability | Admin | Member | Contributor | Viewer |
|---|---|---|---|---|
| Update / delete workspace | ✅ | | | |
| Add admins | ✅ | | | |
| Add members or lower | ✅ | ✅ | | |
| Allow reshare | ✅ | ✅ | | |
| Create / modify databases, mirrored DBs, warehouses | ✅ | ✅ | ✅ | |
| Create workspace identity | ✅ | | | |
| Connect workspace to Git | ✅ | | | |
| Read content of pipelines / notebooks / SJDs / models / experiments / eventstreams | ✅ | ✅ | ✅ | ✅ |
| Read KQL DBs / digital twin / dashboards | ✅ | ✅ | ✅ | ✅ |
| Connect to Lakehouse / Warehouse SQL endpoint | ✅ | ✅ | ✅ | ✅ |
| Read Lakehouse/Warehouse data via T-SQL TDS (`ReadData`) | ✅ | ✅ | ✅ | ✅ |
| Read via OneLake APIs / Spark (`ReadAll`) | ✅ | ✅ | ✅ | |
| Read via Lakehouse explorer (`ReadAll`) | ✅ | ✅ | ✅ | |
| Subscribe to OneLake events | ✅ | ✅ | ✅ | |
| Write/delete pipelines / notebooks / SJDs / models / streams | ✅ | ✅ | ✅ | |
| Write/delete Eventhouses, KQL DBs, Lakehouses, Warehouses, shortcuts | ✅ | ✅ | ✅ | |
| Execute or cancel notebooks / SJDs / pipelines | ✅ | ✅ | ✅ | |
| View execution output | ✅ | ✅ | ✅ | ✅ |
| Schedule data refreshes via OPDG | ✅ | ✅ | ✅ | |
| Modify gateway connection settings | ✅ | ✅ | ✅ | |

Notes:
- Roles can be assigned to users, **security groups**, M365 groups, distribution lists.
- **Service principals** can be assigned to roles — inherit same API permissions.
- Multi-group membership → user gets the **highest** role.
- `Read all with SQL analytics endpoint` grants endpoint-only access; `Read all with Apache Spark` adds OneLake/Spark access.

## Item permissions (sharing)
Direct item share — user sees only that item, not the workspace.

| Permission | See metadata | See data via SQL | See data via OneLake |
|---|---|---|---|
| Read | ✅ | | |
| ReadData | | ✅ | |
| ReadAll | | | ✅ * |

\* When OneLake security is enabled, ReadAll only grants access if `DefaultReader` role is in use; otherwise governed by data access roles.

## OneLake security (preview)
Granular RBAC inside OneLake — enforced consistently across all Fabric engines and
authorized third-party engines.

Each role has:
1. **Data** — tables / folders covered.
2. **Permission** — what the role grants.
3. **Members** — users.
4. **Constraints** — RLS (rows) or CLS (columns).

Behavior:
- Granted to **Viewers** or users with **Read** permission on the item.
- Admin / Member / Contributor are **NOT** restricted by OneLake security roles.
- **`DefaultReader` role** auto-exists in every lakehouse; gives `ReadAll` blanket access. Edit or delete to remove the default.
- Authorized engine model → external engines can register, fetch policies, enforce table perms / RLS / CLS at query time. **OneLake remains source of truth**.

## Compute permissions
Engine-specific data plane permissions (e.g., SQL endpoint, semantic model). Use **only** when
OneLake security can't express what's needed; otherwise prefer OneLake security to ensure
consistent enforcement across engines.

## Authentication
- **Microsoft Entra ID** for all OneLake auth.
- **Service principals**: tenant admin must enable SPNs in Developer Settings.

## Audit logs
- Track via "Track user activities in Microsoft Fabric".
- OneLake operation names mirror ADLS APIs (e.g., `CreateFile`, `DeleteFile`).
- **Read requests and Fabric-workload requests are NOT logged** in OneLake audit.

## Encryption
| State | Mechanism |
|---|---|
| At rest | Microsoft-managed keys (FIPS 140-2). Optional **CMK** for additional protection. |
| In transit (Microsoft↔Microsoft) | TLS 1.2+ (negotiates 1.3). |
| Inbound to OneLake | TLS 1.2+; tries 1.3. |
| Outbound to customer infra | Prefers secure but may fall back to TLS 1.0. |

## Networking
- Set up **Private Links** for inbound to Fabric.
- Tenant setting: **Allow apps running outside of Fabric to access data via OneLake** (Admin → OneLake). Off → only Fabric workloads can read OneLake; on → external apps via ADLS APIs / OneLake File Explorer can.

## Sensitivity labels
- Inherited via Microsoft Purview Information Protection.
- Apply to lakehouses, notebooks, etc.; propagate downstream through some lineage paths.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/fundamentals/roles-workspaces
- https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security
