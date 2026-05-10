# Bootstrap prompt

After you clone this repo and have Claude Code installed, paste the prompt
below into a fresh Claude Code session run from the repo root. Claude will
detect what's installed, install what's missing, fetch your Fabric workspace
inventory via the REST API, and configure the agent end-to-end.

---

## The prompt

```
Bootstrap me as a Virtual Data Engineer Agent for Microsoft Fabric.

Do the following in order, stopping only when you need a real decision from me:

1. Read CLAUDE.md and README.md so you understand the agent's behavior and the
   distributable layout. Read .fabric/README.md for how config works.

2. Run `./init.sh --check` and report what's installed and what's missing.

3. If anything is missing, run `./init.sh --install-deps`. On Windows this uses
   winget; on macOS it uses brew. If it tells me to restart my shell after
   installing Node, stop and tell me.

4. Run `az login` — this opens a browser. Wait for me to confirm I'm logged in.

5. Once authenticated, list my Fabric workspaces by hitting the Fabric REST API:
       TOKEN=$(az account get-access-token --resource https://api.fabric.microsoft.com --query accessToken -o tsv)
       curl -s -H "Authorization: Bearer $TOKEN" https://api.fabric.microsoft.com/v1/workspaces | jq '.value[] | {id, displayName, capacityId}'
   Show me the list and ask which workspace to use as Dev, Staging, and Prod
   (any can be skipped).

6. For each chosen workspace, list its lakehouses via:
       curl -s -H "Authorization: Bearer $TOKEN" "https://api.fabric.microsoft.com/v1/workspaces/<ws_id>/items?type=Lakehouse" | jq '.value[] | {id, displayName}'
   Ask me which lakehouses are Bronze, Silver, and Gold for each environment.

7. Run `./init.sh` and answer the prompts using the IDs from steps 5 and 6.
   Use my tenant ID from `az account show --query tenantId -o tsv`.

8. Verify the renders by listing notebooks/bronze/examples/, notebooks/silver/examples/,
   notebooks/gold/examples/ and confirming each has both a .template.ipynb and a .ipynb file.

9. Update my personal memory (~/.claude/projects/c--code-virtual-de-agent/memory/):
   - Set up workspace_dev.md, workspace_staging.md, workspace_prod.md with the IDs.
   - Set up fabric_ids.md as the canonical lookup.
   - Create user_<my-name>.md after asking my name and role.
   - Update MEMORY.md index.

10. Tell me what to do next: open one of the example notebooks in Fabric and
    run it, or ask the agent to scaffold a new notebook for one of my real
    sources.

Skip steps that don't apply. Don't ask me for IDs you can fetch via the API.
Stop and ask only when there's a real choice (which workspace is Dev, what's
my name, etc.).
```

---

## What you'll need before starting

- Microsoft Fabric workspace(s) — at least Dev. Staging and Prod optional.
- An Entra ID account with access to those workspaces.
- A terminal at the repo root.
- Internet access for `az login` and Microsoft Learn lookups.

## What it does NOT do

- It does **not** install Fabric CLI (`fab`). The agent uses Fabric REST API
  via `az` access tokens, no Fabric CLI required.
- It does **not** create workspaces or lakehouses for you. It assumes you have
  them already in Fabric.
- It does **not** push notebooks to Fabric automatically. After init, you
  upload the rendered `notebooks/<layer>/examples/*.ipynb` to your workspace
  manually or via `fab` / REST / VS Code Fabric extension.
