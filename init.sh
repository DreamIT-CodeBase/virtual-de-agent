#!/usr/bin/env bash
# init.sh — Initialize the Virtual DE Agent for Microsoft Fabric.
#
# Phases:
#   1. Dependency check (node, npm, jq, Azure CLI, Claude Code)
#   2. Prompt for tenant / workspace / lakehouse GUIDs
#   3. Write .fabric/config.json
#   4. Render notebooks/<layer>/**/*.template.ipynb → *.ipynb (substituted)
#
# Usage:
#   ./init.sh                  # default: check deps, then configure
#   ./init.sh --install-deps   # auto-install missing deps (macOS via brew, Windows via winget), then configure
#   ./init.sh --check          # check deps only — no install, no configure
#   ./init.sh --reapply        # re-render notebooks from existing .fabric/config.json (no prompts)
#
# Idempotent — safe to re-run.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$REPO_ROOT/.fabric"
CONFIG_FILE="$CONFIG_DIR/config.json"
EXAMPLE_FILE="$CONFIG_DIR/config.example.json"

INSTALL_DEPS=false
REAPPLY=false
CHECK_ONLY=false

for arg in "$@"; do
  case "$arg" in
    --install-deps) INSTALL_DEPS=true ;;
    --reapply)      REAPPLY=true ;;
    --check)        CHECK_ONLY=true ;;
    -h|--help)
      cat <<'HELP'
Usage:
  ./init.sh                  Configure the agent (assumes deps present)
  ./init.sh --install-deps   Install missing deps (Node, jq, Azure CLI, Claude Code), then configure
  ./init.sh --check          Check deps only — no install, no configure
  ./init.sh --reapply        Re-render notebooks from existing .fabric/config.json
HELP
      exit 0
      ;;
    *) echo "Unknown arg: $arg" >&2; exit 1 ;;
  esac
done

# ── Detect OS ────────────────────────────────────────────────────────────────
case "$(uname -s)" in
  Darwin)               OS=macos ;;
  MINGW*|MSYS*|CYGWIN*) OS=windows ;;
  *)                    OS=other ;;
esac

# ── Dependency definitions ───────────────────────────────────────────────────
REQUIRED_DEPS=(node npm jq az claude)

dep_desc() {
  case "$1" in
    node)   echo "Node.js (ships npm; required by Claude Code)" ;;
    npm)    echo "npm (Node package manager)" ;;
    jq)     echo "jq (JSON processor — used by this script)" ;;
    az)     echo "Azure CLI (Fabric REST API authentication)" ;;
    claude) echo "Claude Code (the agent CLI)" ;;
    *)      echo "$1" ;;
  esac
}

check_dep() { command -v "$1" >/dev/null 2>&1; }

list_missing() {
  local out=()
  for d in "${REQUIRED_DEPS[@]}"; do
    if ! check_dep "$d"; then out+=("$d"); fi
  done
  printf '%s\n' "${out[@]+"${out[@]}"}"
}

print_dep_status() {
  echo "Dependency status:"
  for d in "${REQUIRED_DEPS[@]}"; do
    if check_dep "$d"; then
      local v
      # `|| true` guards against SIGPIPE from head closing the pipe early
      v="$("$d" --version 2>&1 | head -n1 || true)"
      printf '  ✓ %-7s %s\n' "$d" "$v"
    else
      printf '  ✗ %-7s MISSING — %s\n' "$d" "$(dep_desc "$d")"
    fi
  done
}

# ── macOS install via Homebrew ───────────────────────────────────────────────
install_macos() {
  if ! check_dep brew; then
    cat <<'EOF'

Homebrew is required for macOS auto-install. Install it first:

  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

Then re-run:  ./init.sh --install-deps
EOF
    exit 1
  fi

  check_dep node || { echo "→ brew install node";       brew install node; }
  check_dep jq   || { echo "→ brew install jq";         brew install jq; }
  check_dep az   || { echo "→ brew install azure-cli";  brew install azure-cli; }

  if ! check_dep claude; then
    if ! check_dep npm; then
      echo "npm is missing after Node install — restart your shell and re-run ./init.sh --install-deps" >&2
      exit 1
    fi
    echo "→ npm install -g @anthropic-ai/claude-code"
    npm install -g @anthropic-ai/claude-code
  fi
}

# ── Windows install via winget ───────────────────────────────────────────────
install_windows() {
  if ! check_dep winget; then
    cat <<'EOF'

winget (Windows Package Manager) is required for Windows auto-install.
On Windows 10/11, install "App Installer" from the Microsoft Store, then re-run:
  ./init.sh --install-deps
EOF
    exit 1
  fi

  local FLAGS="-e --accept-source-agreements --accept-package-agreements --silent"

  check_dep node || { echo "→ winget install OpenJS.NodeJS.LTS"; winget install $FLAGS --id OpenJS.NodeJS.LTS; }
  check_dep jq   || { echo "→ winget install jqlang.jq";          winget install $FLAGS --id jqlang.jq; }
  check_dep az   || { echo "→ winget install Microsoft.AzureCLI"; winget install $FLAGS --id Microsoft.AzureCLI; }

  # winget doesn't refresh PATH for the current shell — try common Node install location
  if ! check_dep npm && [[ -x "/c/Program Files/nodejs/npm.cmd" ]]; then
    export PATH="/c/Program Files/nodejs:$PATH"
  fi

  if ! check_dep npm; then
    cat <<'EOF'

Node.js was installed but npm isn't on this shell's PATH.
Close this terminal, open a fresh one, and re-run:
  ./init.sh --install-deps
EOF
    exit 1
  fi

  if ! check_dep claude; then
    echo "→ npm install -g @anthropic-ai/claude-code"
    npm install -g @anthropic-ai/claude-code
  fi
}

run_install() {
  case "$OS" in
    macos)   install_macos ;;
    windows) install_windows ;;
    *)
      cat <<EOF
Auto-install supports macOS (brew) and Windows (winget) only.
Detected OS: $OS

Install manually:
  Node.js:     https://nodejs.org    (LTS recommended)
  jq:          https://stedolan.github.io/jq/
  Azure CLI:   https://learn.microsoft.com/cli/azure/install-azure-cli
  Claude Code: npm install -g @anthropic-ai/claude-code
EOF
      exit 1
      ;;
  esac
}

# ── Pre-flight: dependency check ─────────────────────────────────────────────
mapfile -t MISSING < <(list_missing)

if [[ ${#MISSING[@]} -eq 0 ]]; then
  if $CHECK_ONLY; then
    print_dep_status
    echo
    echo "✓ All dependencies present."
    exit 0
  fi
  echo "✓ All dependencies present (node, npm, jq, az, claude)"
else
  print_dep_status
  echo

  if $INSTALL_DEPS; then
    echo "Installing missing: ${MISSING[*]}"
    echo
    run_install
    echo
    echo "Re-checking..."
    mapfile -t MISSING < <(list_missing)
    if [[ ${#MISSING[@]} -gt 0 ]]; then
      echo "Still missing after install: ${MISSING[*]}" >&2
      echo "Restart your shell and re-run: ./init.sh --install-deps" >&2
      exit 1
    fi
    print_dep_status
    echo
  elif $CHECK_ONLY; then
    echo "Run with --install-deps to auto-install."
    exit 1
  else
    cat <<EOF

Missing: ${MISSING[*]}

Run one of:
  ./init.sh --install-deps    Auto-install (macOS via brew, Windows via winget)
  ./init.sh --check           Status only

Or install manually:
  macOS:    brew install node jq azure-cli && npm install -g @anthropic-ai/claude-code
  Windows:  winget install -e --id OpenJS.NodeJS.LTS && winget install -e --id jqlang.jq && winget install -e --id Microsoft.AzureCLI && npm install -g @anthropic-ai/claude-code
EOF
    exit 1
  fi
fi

if $CHECK_ONLY; then
  exit 0
fi

# ── Sanity checks for repo state ─────────────────────────────────────────────
if [[ ! -f "$EXAMPLE_FILE" ]]; then
  echo "Error: $EXAMPLE_FILE missing. Are you running this from the repo root?" >&2
  exit 1
fi

# ── Prompt helpers ───────────────────────────────────────────────────────────
prompt_guid() {
  local label="$1"
  local default="${2:-}"
  local value
  if [[ -n "$default" && "$default" != "00000000-0000-0000-0000-000000000000" ]]; then
    read -r -p "$label [$default]: " value
    value="${value:-$default}"
  else
    read -r -p "$label: " value
  fi
  if [[ ! "$value" =~ ^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$ ]]; then
    echo "Warning: '$value' does not look like a GUID. Continuing." >&2
  fi
  echo "$value"
}

prompt_text() {
  local label="$1"
  local default="${2:-}"
  local value
  if [[ -n "$default" ]]; then
    read -r -p "$label [$default]: " value
    value="${value:-$default}"
  else
    read -r -p "$label: " value
  fi
  echo "$value"
}

# ── Load existing or fresh config ────────────────────────────────────────────
if [[ -f "$CONFIG_FILE" ]] && ! $REAPPLY; then
  echo
  echo "Existing config found at $CONFIG_FILE."
  read -r -p "Overwrite? [y/N]: " yn
  if [[ "${yn,,}" != "y" ]]; then
    echo "Keeping existing config. Use --reapply to re-render notebooks without prompts."
    exit 0
  fi
fi

if $REAPPLY; then
  if [[ ! -f "$CONFIG_FILE" ]]; then
    echo "Error: --reapply needs an existing $CONFIG_FILE." >&2
    exit 1
  fi
  echo "Re-applying from existing $CONFIG_FILE..."
else
  cat <<'EOF'

╔════════════════════════════════════════════════════════════╗
║  Virtual DE Agent — Microsoft Fabric initialization        ║
╚════════════════════════════════════════════════════════════╝

You'll be prompted for the GUIDs of your Fabric workspaces and
lakehouses. Find them via the Fabric portal → workspace settings,
or call Fabric REST: https://api.fabric.microsoft.com/v1/workspaces
(authenticate first with: az login).

Press Enter to accept any bracketed default. Leave Staging and
Prod values as zeros if you don't have those workspaces yet.

EOF

  TENANT_ID=$(prompt_guid "Tenant ID")

  echo
  echo "── Dev workspace ─────────────────────────────────────────────"
  DEV_WS_NAME=$(prompt_text  "Dev workspace name")
  DEV_WS_ID=$(prompt_guid    "Dev workspace ID")
  DEV_BR_NAME=$(prompt_text  "Dev Bronze lakehouse name" "br_lk")
  DEV_BR_ID=$(prompt_guid    "Dev Bronze lakehouse ID")
  DEV_SLV_NAME=$(prompt_text "Dev Silver lakehouse name" "slv_lk")
  DEV_SLV_ID=$(prompt_guid   "Dev Silver lakehouse ID")
  DEV_GD_NAME=$(prompt_text  "Dev Gold lakehouse name"   "gd_lk")
  DEV_GD_ID=$(prompt_guid    "Dev Gold lakehouse ID")

  echo
  echo "── Staging workspace (leave blank to skip) ───────────────────"
  STG_WS_NAME=$(prompt_text  "Staging workspace name" "")
  STG_WS_ID=$(prompt_guid    "Staging workspace ID"   "00000000-0000-0000-0000-000000000000")
  STG_BR_ID=$(prompt_guid    "Staging Bronze lakehouse ID" "00000000-0000-0000-0000-000000000000")
  STG_SLV_ID=$(prompt_guid   "Staging Silver lakehouse ID" "00000000-0000-0000-0000-000000000000")
  STG_GD_ID=$(prompt_guid    "Staging Gold lakehouse ID"   "00000000-0000-0000-0000-000000000000")

  echo
  echo "── Production workspace (leave blank to skip) ────────────────"
  PRD_WS_NAME=$(prompt_text  "Prod workspace name" "")
  PRD_WS_ID=$(prompt_guid    "Prod workspace ID"   "00000000-0000-0000-0000-000000000000")
  PRD_BR_ID=$(prompt_guid    "Prod Bronze lakehouse ID" "00000000-0000-0000-0000-000000000000")
  PRD_SLV_ID=$(prompt_guid   "Prod Silver lakehouse ID" "00000000-0000-0000-0000-000000000000")
  PRD_GD_ID=$(prompt_guid    "Prod Gold lakehouse ID"   "00000000-0000-0000-0000-000000000000")

  jq -n \
    --arg tenant_id "$TENANT_ID" \
    --arg dev_ws_name "$DEV_WS_NAME" --arg dev_ws_id "$DEV_WS_ID" \
    --arg dev_br_name "$DEV_BR_NAME" --arg dev_br_id "$DEV_BR_ID" \
    --arg dev_slv_name "$DEV_SLV_NAME" --arg dev_slv_id "$DEV_SLV_ID" \
    --arg dev_gd_name "$DEV_GD_NAME" --arg dev_gd_id "$DEV_GD_ID" \
    --arg stg_ws_name "$STG_WS_NAME" --arg stg_ws_id "$STG_WS_ID" \
    --arg stg_br_id "$STG_BR_ID" --arg stg_slv_id "$STG_SLV_ID" --arg stg_gd_id "$STG_GD_ID" \
    --arg prd_ws_name "$PRD_WS_NAME" --arg prd_ws_id "$PRD_WS_ID" \
    --arg prd_br_id "$PRD_BR_ID" --arg prd_slv_id "$PRD_SLV_ID" --arg prd_gd_id "$PRD_GD_ID" \
    '{
      tenant_id: $tenant_id,
      environments: {
        dev: {
          workspace_name: $dev_ws_name,
          workspace_id:   $dev_ws_id,
          lakehouses: {
            bronze: { name: $dev_br_name,  id: $dev_br_id  },
            silver: { name: $dev_slv_name, id: $dev_slv_id },
            gold:   { name: $dev_gd_name,  id: $dev_gd_id  }
          }
        },
        staging: {
          workspace_name: $stg_ws_name,
          workspace_id:   $stg_ws_id,
          lakehouses: {
            bronze: { name: "br_lk",  id: $stg_br_id  },
            silver: { name: "slv_lk", id: $stg_slv_id },
            gold:   { name: "gd_lk",  id: $stg_gd_id  }
          }
        },
        prod: {
          workspace_name: $prd_ws_name,
          workspace_id:   $prd_ws_id,
          lakehouses: {
            bronze: { name: "br_lk",  id: $prd_br_id  },
            silver: { name: "slv_lk", id: $prd_slv_id },
            gold:   { name: "gd_lk",  id: $prd_gd_id  }
          }
        }
      },
      onelake_host: "onelake.dfs.fabric.microsoft.com",
      default_runtime: "1.3"
    }' > "$CONFIG_FILE"

  echo
  echo "✓ Wrote $CONFIG_FILE"
fi

# ── Render example notebooks from .template.ipynb sources ────────────────────
DEV_WS_ID=$(jq -r '.environments.dev.workspace_id'           "$CONFIG_FILE")
DEV_BR_ID=$(jq -r '.environments.dev.lakehouses.bronze.id'   "$CONFIG_FILE")
DEV_SLV_ID=$(jq -r '.environments.dev.lakehouses.silver.id'  "$CONFIG_FILE")
DEV_GD_ID=$(jq -r '.environments.dev.lakehouses.gold.id'     "$CONFIG_FILE")
ONELAKE_HOST=$(jq -r '.onelake_host'                         "$CONFIG_FILE")

rendered=0
while IFS= read -r tpl; do
  out="${tpl%.template.ipynb}.ipynb"
  sed \
    -e "s|<WORKSPACE_ID_DEV>|$DEV_WS_ID|g" \
    -e "s|<LAKEHOUSE_ID_BRONZE_DEV>|$DEV_BR_ID|g" \
    -e "s|<LAKEHOUSE_ID_SILVER_DEV>|$DEV_SLV_ID|g" \
    -e "s|<LAKEHOUSE_ID_GOLD_DEV>|$DEV_GD_ID|g" \
    -e "s|<ONELAKE_HOST>|$ONELAKE_HOST|g" \
    "$tpl" > "$out"
  echo "  ↳ rendered $(realpath --relative-to="$REPO_ROOT" "$out" 2>/dev/null || echo "$out")"
  rendered=$((rendered+1))
done < <(find "$REPO_ROOT/notebooks" -name '*.template.ipynb' -type f)

if [[ $rendered -eq 0 ]]; then
  echo "Note: no *.template.ipynb files found under notebooks/. Nothing to render."
else
  echo
  echo "✓ Rendered $rendered notebook(s) from templates."
fi

cat <<'EOF'

Next steps:
  1. Authenticate to Azure / Fabric:    az login
  2. Open Claude Code in this repo:     claude
  3. Ask: "scaffold a bronze ingest notebook for <your source>"
  4. Or run an example end-to-end:
       notebooks/bronze/examples/brz_pokemon_ingest.ipynb
       notebooks/silver/examples/slv_pokemon_abilities_transform.ipynb
       notebooks/gold/examples/gld_pokemon_summary_daily.ipynb

Re-run anytime with:  ./init.sh --reapply
EOF
