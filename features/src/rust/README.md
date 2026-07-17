
# Rust (rust)

Installs Rust toolchain via rustup with native build dependencies

## Example Usage

```json
"features": {
    "ghcr.io/gus-costa/devcontainers/features/rust:1": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Default toolchain to install (e.g., stable, 1.92.0). Projects with a rust-toolchain.toml auto-install their pinned toolchain on first build. | string | stable |

## Customizations

### VS Code Extensions

- `rust-lang.rust-analyzer`



---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/gus-costa/devcontainers/blob/main/features/src/rust/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
