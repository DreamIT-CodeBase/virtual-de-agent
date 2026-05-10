# Fabric Data Engineering VS Code Extension

## What it provides
Brings Fabric DE into VS Code:
- **Workspaces** — manage multiple Fabric workspaces.
- **Notebooks** — create/edit/run locally; execute on remote Spark compute.
- **Spark Job Definitions** — full CRUD.
- **Environments** — explore/inspect compute, libraries, Spark config; manage in VFS mode.
- **Lakehouses** — browse tables/files, preview, copy paths.
- **Container/Docker** — develop notebooks in Docker containers.
- **Web experience** — develop notebooks via VS Code web.

## Prerequisites
- VS Code installed.
- **Jupyter** VS Code extension installed (Marketplace).
- Fabric workspace.

## Install
- Extensions view (Ctrl+Shift+X / Cmd+Shift+X) → search **Fabric Data Engineering VS Code** → Install.
- Or install from VS Code Marketplace.
- Restart VS Code if prompted.

## Sign in
- Command palette (Ctrl/Cmd+Shift+P) → **Fabric Data Engineering: Sign In**.
- Browser opens for auth → status bar shows account on success.
- Multi-tenant: one tenant chosen automatically; can switch via account name in status bar.
- Sign out: command **Fabric Data Engineering: Sign Out**.

## Workspace selection (two modes)

### Local mode
- Items downloaded to a local working directory; sync changes back to Fabric.
- Activity bar → Fabric Data Engineering icon → **Select Workspace** (or Switch Workspace icon).
- Set local working dir: **Fabric Data Engineering: Set Local Work Folder**.

### VFS mode (Virtual File System)
- Edit workspace items as **remote files** without download.
- Supports **multiple workspaces in a single VS Code window** (side-by-side).
- Enter VFS mode: **Open a Remote Window** → **Open Fabric Data Engineering Workspaces**.
- Best for managing notebooks/environments across workspaces.

## Command palette tips
- Open palette → type "Fabric Data Engineering" to filter all extension commands.

## Source URLs
- https://learn.microsoft.com/en-us/fabric/data-engineering/setup-vs-code-extension
