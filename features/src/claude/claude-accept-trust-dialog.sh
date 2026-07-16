#!/bin/bash
# Marks the container's workspace folder as trusted in ~/.claude.json so Claude
# Code doesn't show the "Do you trust the files in this folder?" dialog on first
# launch inside the container.
#
# Claude Code keys per-project state in ~/.claude.json under
# projects["<absolute-workspace-path>"] (the raw path, not sanitized). That path
# isn't known at install time - ${containerWorkspaceFolder} isn't resolved inside
# a feature's metadata - so it's derived at runtime here from the working
# directory (devcontainer lifecycle commands run from the workspace folder root),
# overridable via CLAUDE_CONTAINER_WORKSPACE_FOLDER for manual runs.
#
# Run via postStartCommand so it re-applies on every container start. The merge
# is idempotent and preserves any existing ~/.claude.json content.

set -euo pipefail

WORKSPACE_FOLDER="${CLAUDE_CONTAINER_WORKSPACE_FOLDER:-$PWD}"
CONFIG="$HOME/.claude.json"

# Seed an empty object if the config is missing so jq has something to merge into.
[ -f "$CONFIG" ] || echo '{}' > "$CONFIG"

# jq creates .projects and the nested project object if absent, and leaves every
# other field untouched. Write to a temp file and move into place so a failed
# run can't leave the config truncated.
tmp="$(mktemp)"
jq --arg project "$WORKSPACE_FOLDER" \
    '.projects[$project].hasTrustDialogAccepted = true' \
    "$CONFIG" > "$tmp"
mv "$tmp" "$CONFIG"
