# Microsoft Fabric API for GraphQL

## What it is
A managed **GraphQL data access layer** for Fabric. Clients query exactly the fields they
need from one or more Fabric data sources via a single endpoint. Fabric **auto-generates**
the schema, resolvers, and endpoint — no backend code to write.

## Why GraphQL vs alternatives
| Approach | Pain |
|---|---|
| Direct DB connection (ODBC/JDBC) | Schema coupling, driver/connstring management |
| Custom REST APIs | Build/maintain controllers + versions; over/under-fetch |
| **GraphQL (Fabric)** | Auto schema from sources; query exactly what you need; single endpoint; type-safe; introspectable |

Strengths:
- Single roundtrip for related data (no N+1).
- Schema evolution **without versioning** — additive changes don't break clients.
- Fan-out queries across multiple sources.

## Audience
- Application devs (web/mobile consuming Fabric data).
- Data engineers exposing Fabric to apps without writing API code.
- Integration devs / BI app devs / data scientists.

## Workflow
1. Create a **GraphQL API** item in your Fabric workspace.
2. Connect data sources (lakehouses, warehouses, databases).
3. Choose objects to expose (tables, views, stored procedures).
4. (Optional) Define relationships.
5. Configure permissions.

Fabric generates schema + resolvers, returns an endpoint URL ready to accept queries.

## Supported data sources
- Microsoft Fabric **Data Warehouse**
- Microsoft Fabric **SQL database**
- Microsoft Fabric **Lakehouse via SQL Analytics Endpoint**
- Microsoft Fabric **Mirrored Databases via SQL Analytics Endpoint**, including:
  - Azure SQL Database
  - Azure SQL Managed Instance
  - Azure Cosmos DB
  - Microsoft Fabric SQL Database
  - Azure Databricks
  - Snowflake
  - Open mirrored databases
  - Azure SQL database

## Capabilities
- **Automatic schema generation** — discovery + maps DB types to GraphQL types.
- **Query and mutation generation** — based on data structure.
- **Resolver generation** — Fabric handles the data fetch.
- **Local testing code** generation for quick start.
- **Multi-source fan-out** queries.
- Supports tables, views, **stored procedures** in SQL DBs/warehouses.
- **Selective exposure** — pick objects/columns.
- **Relationship modeling** — 1:1, 1:N, N:M.
- **Performance dashboard + request logging** for observability.

## Schema evolution (no versioning)
- **Additive** changes only — new types/fields don't break existing queries.
- Mark fields **deprecated** rather than removing.
- **Single endpoint** persists across schema changes.

## Editor
Built-in editor with:
- Results pane.
- Query/mutation parameters.
- IntelliSense for GraphQL syntax + schema names.
- Useful for development and ad-hoc testing.

## Integration with AI / Model Context Protocol
- Build a local GraphQL **MCP server** to plug AI agents into Fabric data via the API for
  GraphQL.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/api-graphql-overview

---

## Connecting client applications (auth flow)

### Required permissions matrix
| API caller | Data source connectivity | API permission | Source permission | Entra scope |
|---|---|---|---|---|
| User Principal (UPN) | SSO (passthrough) | Run Queries and Mutations | Read/Write to UPN at source | `GraphQLApi.Execute.All` |
| Service Principal (SPN) | SSO | Run Queries and Mutations | Read/Write to SPN at source | n/a |
| User Principal | Saved credentials | Run Queries and Mutations | Read/Write granted to the connection | `GraphQLApi.Execute.All` |
| Service Principal | Saved credentials | Run Queries and Mutations | Read/Write to SPN at source | n/a |

### Microsoft Entra app registration steps
1. Register the app → record **Application (client) ID** and **Directory (tenant) ID**.
2. API permissions → **PowerBI Service** → **Delegated permissions** →
   `GraphQLApi.Execute.All`. (Admin consent typically not required.)
3. Authentication → Add platform **Single-page application** for browser apps with
   PKCE flow (e.g., React) or **Mobile and desktop applications** for cross-origin issues.
4. For local dev React: redirect URI `http://localhost:3000`.
5. Advanced → "Allow public client flows" → **Yes** if needed for native flows.

### Required scope literal
```
https://analysis.windows.net/powerbi/api/GraphQLApi.Execute.All
```
Don't remove or modify — auth fails otherwise.

### Sample app
```bash
git clone https://github.com/microsoft/fabric-samples.git
cd fabric-samples/docs-samples/data-engineering/GraphQL/React
# Edit src/authConfig.js with endpoint, clientId, tenantId
npm install && npm start  # opens http://localhost:3000
```

## Source URLs (added)
- https://learn.microsoft.com/en-us/fabric/data-engineering/connect-apps-api-graphql
