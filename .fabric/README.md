# `.fabric/` — Workspace configuration

This folder holds **your** Microsoft Fabric workspace identity. It is the single
source of truth for tenant, workspace, and lakehouse IDs used by the Virtual DE
Agent and the example notebooks.

## Files

| File | Purpose | Tracked in Git? |
|---|---|---|
| `config.example.json` | Template — copy this | ✅ Yes |
| `config.json` | **Your real values** — populated by `init.sh` | ❌ No (gitignored) |

## How to populate

From the repo root:

```bash
./init.sh --install-deps   # first-time setup: also installs node, jq, az, claude
# or
./init.sh                  # if you already have node, jq, az, claude
# or
./init.sh --check          # just check what's installed
```

The script prompts for your tenant ID, workspace IDs (Dev / Staging / Prod), and
lakehouse IDs, writes `config.json`, then substitutes the placeholders inside the
example notebooks under `notebooks/<layer>/examples/`.

If you only have a Dev workspace right now, you can leave Staging and Prod as
zeros — the agent will treat them as unconfigured and refuse to deploy there.

## What the agent reads

The agent reads `.fabric/config.json` whenever it generates a new notebook or
fills in workspace-specific values. **Notebooks themselves do not load this file
at runtime** — that would conflict with Fabric's pipeline-parameter model. Values
are baked into the notebook's parameters cell at notebook-generation time.

## Updating IDs

Edit `config.json` directly, then run `./init.sh --reapply` to re-render the
example notebooks from the canonical `*.template.ipynb` sources using the new
values. Idempotent — safe to re-run.

## Security

`config.json` contains GUIDs only — **no secrets**. Service principal credentials,
client secrets, and SAS tokens belong in Azure Key Vault, never here.
