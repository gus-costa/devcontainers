#!/bin/bash
# Links the container's default Claude Code project-history directory to the
# repo-local transcripts directory used by the host's Claude Code wrapper, so
# session transcripts stay in one place regardless of which side wrote them.
#
# The host wrapper stores transcripts at <cwd>/.claude/transcripts, inside
# the repo itself, so it's already shared into the container via the
# top-level workspaceMount bind mount - no extra mount needed here.
#
# Claude Code's own (unwrapped) default location is ~/.claude/projects/<name>,
# where <name> is derived from the absolute working directory by replacing
# every character that is not [a-zA-Z0-9] with "-" (see specs/feature-claude.md).
# This script symlinks that default container-side location to the repo-local
# transcripts directory, so a container Claude Code without the wrapper still
# ends up writing into the same place as the host.
#
# Run via postStartCommand so it re-links on every container start. The
# container workspace folder is taken from the working directory: devcontainer
# lifecycle commands run from the workspace folder root. It can be overridden
# with CLAUDE_CONTAINER_WORKSPACE_FOLDER for manual runs. (Feature metadata
# can't set that env var from ${containerWorkspaceFolder} - that substitution
# isn't resolved inside a feature's containerEnv - hence deriving it here.)

set -euo pipefail

sanitize() {
    printf '%s' "$1" | sed -E 's/[^a-zA-Z0-9]/-/g'
}

WORKSPACE_FOLDER="${CLAUDE_CONTAINER_WORKSPACE_FOLDER:-$PWD}"

CONTAINER_SANITIZED="$(sanitize "$WORKSPACE_FOLDER")"

# Claude Code truncates names longer than 200 chars and appends a content
# hash we can't reproduce here. Bail out rather than link to the wrong
# directory in that (rare) case.
if [ ${#CONTAINER_SANITIZED} -gt 200 ]; then
    echo "claude-link-project-history: container workspace path sanitizes to more than 200 chars, skipping (Claude Code's own truncation+hash fallback is not replicated here)" >&2
    exit 0
fi

TRANSCRIPTS_DIR="$WORKSPACE_FOLDER/.claude/transcripts"
LINK="$HOME/.claude/projects/$CONTAINER_SANITIZED"

mkdir -p "$TRANSCRIPTS_DIR"
mkdir -p "$(dirname "$LINK")"

# If a previous run (or Claude Code itself) already created a real directory
# at $LINK, replace it with the symlink. `ln -sfn` alone won't do this: when
# the link path is a real directory (not a symlink), ln places the new link
# inside it instead of replacing it.
if [ -e "$LINK" ] && [ ! -L "$LINK" ]; then
    rm -rf "$LINK"
fi

ln -sfn "$TRANSCRIPTS_DIR" "$LINK"
