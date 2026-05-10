# Virtual Data Engineer Agent for Microsoft Fabric

Initialize Claude Code as an embedded **senior data engineering intern** for
your Microsoft Fabric tenant. The agent knows Fabric's lakehouse + notebook
patterns, follows the conventions in this repo, and scaffolds new bronze /
silver / gold notebooks against your real workspace.

> **v1 scope:** Lakehouse + Notebooks only. Warehouse, T-SQL, Pipelines, SJD,
> Materialized Lake Views, GraphQL, and Livy are documented in the knowledge
> base but not part of v1's first-class scaffolding.

---

## What you get

| Asset | Purpose |
|---|---|
| `CLAUDE.md` (root + per-layer) | Behavioural rules and team conventions Claude reads automatically |
| `fabric-data-engineering/` (27 files) | Microsoft Fabric reference KB — Claude consults this before answering technical questions |
| `notebooks/<layer>/_template_*.template.ipynb` | Clean starter notebooks for new bronze / silver / gold work |
| `notebooks/<layer>/examples/*.template.ipynb` | Worked Pokémon medallion example, end-to-end |
| `init.sh` | First-run setup that wires the templates to your Fabric workspace |
| `.fabric/config.example.json` | Schema for your tenant / workspace / lakehouse IDs |
| `.mcp.json` | Fabric MCP server wiring (optional but recommended) |

---

## Prerequisites

`init.sh` checks for these and can auto-install on macOS (Homebrew) and
Windows (winget):

| Tool | Why | Auto-installable |
|---|---|---|
| `bash` | Runs `init.sh` (use Git Bash on Windows) | — (system) |
| `node` + `npm` | Required by Claude Code | ✅ |
| `jq` | `init.sh` writes `.fabric/config.json` | ✅ |
| `az` (Azure CLI) | Authenticates Fabric REST API calls (`az login`) | ✅ |
| `claude` (Claude Code) | The agent itself | ✅ via `npm install -g @anthropic-ai/claude-code` |

You'll also need:
- A **Microsoft Fabric workspace** you can write to (Dev). Staging and Prod are
  optional — leave their IDs as zeros in `init.sh` if you don't have them yet.
- (Optional) **Azure service principal** with `Contributor` on Dev/Staging and
  `Reader` on Prod, if you'll use the Fabric MCP server with non-interactive auth.

> Pre-installed in Fabric (do **not** install locally): `pyspark`, `delta-spark`,
> `notebookutils`, `requests`. These come with the Fabric Spark runtime and only
> exist there.

---

## First-run setup

```bash
git clone <your-fork-url> virtual-de-agent
cd virtual-de-agent

./init.sh --install-deps    # checks deps, auto-installs missing ones, then configures
```

If you already have all the deps:

```bash
./init.sh                   # checks deps, then configures
```

`init.sh` prompts you for tenant / workspace / lakehouse GUIDs, writes
`.fabric/config.json` (gitignored), and renders the runnable example notebooks
under `notebooks/<layer>/examples/` from their `*.template.ipynb` sources.

### init.sh flags

| Flag | Use |
|---|---|
| `--check` | Just check dependency status. No install, no configure. |
| `--install-deps` | Install any missing deps, then configure. macOS uses `brew`, Windows uses `winget`. |
| `--reapply` | Re-render notebooks from existing `.fabric/config.json` (no prompts). Use this after editing `config.json` directly. |

After init succeeds, authenticate to Azure:

```bash
az login
```

Then start Claude Code from the repo root:

```bash
claude
```

Claude reads the root `CLAUDE.md` automatically. Try:

> "Scaffold a bronze ingest notebook for Salesforce orders."

The agent uses the knowledge base, the team incremental pattern
([26-team-incremental-pattern.md](fabric-data-engineering/26-team-incremental-pattern.md)),
and the IDs in `.fabric/config.json` to produce a notebook ready to upload to
Fabric.

---

## Repository layout

```
virtual-de-agent/
├── CLAUDE.md                      # Root rules (always loaded)
├── README.md                      # This file
├── init.sh                        # First-run setup
├── .fabric/
│   ├── README.md                  # How config works
│   ├── config.example.json        # Template
│   └── config.json                # Your real IDs (gitignored)
├── .mcp.json                      # Fabric MCP server config
├── .gitignore
├── fabric-data-engineering/       # Microsoft Fabric reference KB (27 files)
├── notebooks/
│   ├── bronze/
│   │   ├── CLAUDE.md
│   │   ├── _template_bronze_ingest.template.ipynb
│   │   └── examples/
│   │       └── brz_pokemon_ingest.template.ipynb
│   ├── silver/
│   │   ├── CLAUDE.md
│   │   ├── _template_silver_transform.template.ipynb
│   │   └── examples/
│   │       └── slv_pokemon_abilities_transform.template.ipynb
│   └── gold/
│       ├── CLAUDE.md
│       ├── _template_gold_aggregate.template.ipynb
│       └── examples/
│           └── gld_pokemon_summary_daily.template.ipynb
└── deploy/CLAUDE.md               # Deployment protocol (rules-only)
```

### Templates vs examples

- **`*.template.ipynb`** — committed to Git with placeholder tokens like
  `<WORKSPACE_ID_DEV>` and `<LAKEHOUSE_ID_BRONZE_DEV>`. Safe to share.
- **`*.ipynb`** — rendered from templates by `init.sh`, contains your real
  GUIDs, gitignored. You upload these to Fabric.

The `_template_*` files in each layer are **clean starters** — copy one, rename,
fill in. The `examples/` files are a **runnable Pokémon medallion** showing
the full pattern end-to-end (Bronze ingest from PokeAPI → Silver MERGE → Gold
aggregation with ZORDER).

---

## Try the Pokémon example end-to-end

After `./init.sh`:

1. Upload `notebooks/bronze/examples/brz_pokemon_ingest.ipynb` to your Dev
   workspace, run with `source_name='pokemon_abilities'`.
2. Upload `notebooks/silver/examples/slv_pokemon_abilities_transform.ipynb`,
   run it.
3. Upload `notebooks/gold/examples/gld_pokemon_summary_daily.ipynb`, run it.

Each notebook validates its own output (row count > 0, schema log, sample
rows). If all three succeed, your workspace is set up correctly and the agent's
patterns work for your tenant.

The example uses a **public, free API** (PokeAPI) so it's safe to run in any
environment without secrets.

---

## How the agent learns about your workspace

Claude has a per-user persistent memory at
`~/.claude/projects/<project-slug>/memory/`. As you work with the agent, it
captures:

- Your **role and preferences** (`user_<you>.md`)
- Your **workspace IDs** (`workspace_dev.md`, `workspace_staging.md`, `workspace_prod.md`)
- Your **team conventions** (`team_conventions.md`)

These memory files are personal — not shipped in the repo. The agent reads them
at the start of every conversation, so you don't have to repeat workspace
details. Mention a new lakehouse, capacity, or workflow rule once and it's
remembered next time.

---

## Customizing for your team

1. Edit `CLAUDE.md` to add your team's specific conventions.
2. Edit per-layer `notebooks/<layer>/CLAUDE.md` for layer-specific rules.
3. Add new starter templates as `*.template.ipynb` — `init.sh` picks them up
   automatically.
4. Commit to your fork; team members clone, run `./init.sh` with their own
   workspace IDs.

---

## Security notes

- `.fabric/config.json` contains GUIDs only — **no secrets**.
- Never commit `.env`, service principal secrets, or SAS tokens.
- The Fabric MCP server (`.mcp.json`) uses your Azure CLI auth — no secrets
  required for Claude Code usage.
- For Claude Desktop, copy `claude_desktop_config.example.json` to
  `claude_desktop_config.json` and fill in your service principal values.
  `claude_desktop_config.json` is gitignored.
- Service principal scope: `Contributor` on Dev/Staging, `Reader` on Prod only.

---

## Updating

- **KB refresh:** the `fabric-data-engineering/` directory is a snapshot of
  Microsoft Learn from 2026-04-26. Re-crawl periodically for new Fabric
  features.
- **Claude Code updates:** `npm update -g @anthropic-ai/claude-code`.

---

## Feedback

To improve this distributable, file issues at
<https://github.com/anthropics/claude-code/issues> for Claude Code bugs, or in
your team's fork repo for Fabric-specific patterns.
