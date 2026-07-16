# Base Image Specification

## Location

`images/base/`

## Structure

```
images/base/
├── .devcontainer/
│   ├── devcontainer.json    # Container configuration
│   └── Dockerfile            # Image build definition
├── devcontainer-template.json # Template metadata and options
└── test-project/
    ├── test.sh               # Test validation script
    └── test-utils.sh         # Shared test utilities
```

## Base OS

Debian bookworm-slim

## Options

None.

The timezone is inherited from the host at runtime rather than being a
predefined option (see [Environment Variables](#environment-variables)).

## Installed Packages

**Essential tools:**
- git, vim, curl, ca-certificates, gnupg, sudo, less, unzip, jq, man-db, procps

**Locale/Timezone:**
- locales, tzdata

**Shell:**
- zsh with `zsh-in-docker` for easy configuration of powerlevel10k and plugins.
- Enabled plugins: `git`, `fzf`
- fzf for fuzzy finding

**Git enhancements:**
- git-delta for better diffs with:
  - Side-by-side view
  - Navigation between diff sections
  - Syntax highlighting with color-moved detection
  - Clickable hyperlinks in VS Code format
  - diff3 conflict style for easier merge conflict resolution

## User Configuration

- Non-root user `dev` with UID 1000
- Default shell: zsh
- Home directory: `/home/dev`

## Environment Variables

**Locale:**
- `LANG=en_US.UTF-8`
- `LC_ALL=en_US.UTF-8`
- `LANGUAGE=en_US:en`

**Shell:**
- `SHELL=/bin/zsh`
- `POWERLEVEL9K_DISABLE_GITSTATUS=true`

**Timezone:**
- Inherited from the host by bind-mounting `/etc/localtime` read-only (see [Volumes](#volumes)). Works on macOS and Linux hosts, which do not export a `TZ` environment variable. Unlike `initializeCommand`/`runArgs`, `mounts` is preserved in the published image's metadata label, so image consumers inherit the host timezone too. glibc-based tools (e.g. `date`) read `/etc/localtime` directly; the installed `tzdata` provides the zoneinfo database.
- `TZ` - set by the shell env file (`~/.local/bin/env`, sourced by all shells) for tools that need a zone name rather than the raw `/etc/localtime` file. Node/ICU-based tools such as Claude Code ignore `/etc/localtime` and default to UTC unless `TZ` is set. The IANA name cannot be recovered inside the container (it lives only in the host's `/etc/localtime` symlink, and byte-matching the zoneinfo DB is unreliable across differing host/container tzdata versions), so the current whole-hour UTC offset - read reliably via glibc - is mapped to an `Etc/GMT±N` name that ICU accepts (e.g. `America/Sao_Paulo` → `Etc/GMT+3`). Re-evaluated per shell, so it tracks the host's DST season. A pre-existing `TZ` is respected; half-hour offsets fall back to the glibc default (UTC for Node/ICU).

**Container identification:**
- `DEVCONTAINER=true`

## Build Arguments

| Argument | Default | Description |
|----------|---------|-------------|
| `FZF_VERSION` | `0.67.0` | fzf version to install |

## Volumes

- Shell history persistence (`/home/dev/.local/share/history`) - stores both bash and zsh history
- Host timezone bind mount (`/etc/localtime`, read-only) - inherits the host's timezone

## devcontainer.json

Key settings:
- `remoteUser`: `dev` (non-root user)
- `waitFor: postStartCommand`: ensures features complete initialization before use
- VS Code terminal default profile: zsh

## Usage

Basic:
```json
{
  "image": "ghcr.io/gus-costa/devcontainers/base:1.0"
}
```

With features:
```json
{
  "image": "ghcr.io/gus-costa/devcontainers/base:latest",
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/node:1": {},
    "ghcr.io/gus-costa/devcontainers/features/puppeteer:1": {}
  }
}
```
