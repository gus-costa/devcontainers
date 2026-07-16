# Claude Feature Specification

## Location

`features/claude/`

## Structure

```
features/claude/
├── claude-accept-trust-dialog.sh
├── claude-init-config.json
├── claude-init-settings.json
├── claude-link-project-history.sh
├── devcontainer-feature.json
├── install.sh
└── statusline-command.sh
```

## Options

None.

## Installation

Installs Claude Code CLI via the official installer script from `https://claude.ai/install.sh`.

Creates the `.claude` directory structure in the user's home directory.

Copies a pre-configured `~/.claude.json` with settings optimized for devcontainer use:
- Auto-updates enabled
- Onboarding marked as completed
- Auto-compact disabled

Ships `claude-init-settings.json` to `~/.claude/settings.json` and `statusline-command.sh` to `~/.claude/statusline-command.sh`. These are container-owned (not bind-mounted from the host), so the container doesn't depend on the host's `settings.json`.

## VS Code Extensions

Automatically installs:
- anthropic.claude-code

## Mounts

Configures volumes and bind mounts to share Claude configuration from the host:

**Volume:**
- `claude-code-config-${devcontainerId}` mounted at `/home/dev/.claude` for persistent data. The `${devcontainerId}` suffix scopes the volume to the dev container configuration it belongs to, so each project gets its own volume instead of sharing one across all instances.

**Bind mounts from host `~/.claude/`:**
- `CLAUDE.md` - Custom instructions
- `agents/` - Custom agents
- `commands/` - Custom commands
- `hooks/` - Hook scripts
- `devcontainer-data/.credentials.json` - API credentials

## Project History Sync

The host's Claude Code install uses a wrapper that stores session transcripts at `<cwd>/.claude/transcripts` (inside the repo) instead of Claude Code's default `~/.claude/projects/<name>`. Since that directory is part of the workspace, it's already shared into the container via the top-level `workspaceMount` bind mount - no additional mount is needed for it.

Claude Code's default (unwrapped) transcript location is still `~/.claude/projects/<name>`, where `<name>` is the absolute working directory with every non-alphanumeric character (`[^a-zA-Z0-9]`) replaced by `-` (paths sanitizing to more than 200 chars are truncated and given a hashed suffix instead). To make sure a container-side Claude Code - wrapped or not - ends up writing to the same repo-local transcripts directory as the host, the feature runs `claude-link-project-history.sh` as `postStartCommand` on every container start. It takes the container workspace path from its working directory (lifecycle commands run from the workspace folder root; `CLAUDE_CONTAINER_WORKSPACE_FOLDER` can override it for manual runs), sanitizes that path with the same algorithm Claude Code uses, then symlinks `~/.claude/projects/<name>` to `<containerWorkspaceFolder>/.claude/transcripts`.

Note: the workspace path can't be passed via `containerEnv` from `${containerWorkspaceFolder}` - that substitution variable is not resolved inside a feature's metadata (only `${devcontainerId}` and `${localEnv:*}` are), so it's derived at runtime instead.

## Trust Dialog

Claude Code shows a "Do you trust the files in this folder?" dialog the first time it launches in a directory. The feature suppresses it by setting `projects["<containerWorkspaceFolder>"].hasTrustDialogAccepted` to `true` in `~/.claude.json`, where the key is the absolute workspace path.

That path isn't known at install time (same `${containerWorkspaceFolder}` limitation as project history sync above), so `claude-accept-trust-dialog.sh` runs as `postStartCommand` on every container start. It derives the workspace path from its working directory (overridable via `CLAUDE_CONTAINER_WORKSPACE_FOLDER`) and merges the flag into `~/.claude.json` with `jq`, preserving existing content. The merge is idempotent.

## Usage

```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/claude:1": {}
  }
}
```

## Proxy Considerations

Claude Code respects proxy environment variables set by the proxy feature.
