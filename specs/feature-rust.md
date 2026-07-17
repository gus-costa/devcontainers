# Rust Feature Specification

## Location

`features/rust/`

## Structure

```
features/rust/
├── devcontainer-feature.json
└── install.sh
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `version` | string | `stable` | Default rustup toolchain (e.g., `stable`, `1.92.0`) |

## Installation

Installs rustup as the non-root user (`dev`), so toolchains live in `~/.rustup` and cargo data in `~/.cargo`. The installer is downloaded to a temporary file before execution (avoids the `curl | sh` pattern).

The default toolchain uses the `default` rustup profile, which includes `rustfmt` and `clippy`. Projects with a `rust-toolchain.toml` auto-install their pinned toolchain on the first cargo invocation — this requires `static.rust-lang.org` to be whitelisted in the Squid proxy.

Also installs native build dependencies via apt (skipped when already present):

- `build-essential` - C compiler and linker used by rustc and `-sys` crates
- `pkg-config` - locates system libraries for `-sys` crates
- `cmake` - required by crates such as `aws-lc-sys`
- `protobuf-compiler` - `protoc` for prost/tonic proto codegen

## Environment Variables

- `PATH` - `$HOME/.cargo/bin` is prepended via `/etc/profile.d/rust.sh` and `/etc/zsh/zshenv`

## Usage

Default (stable):
```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/rust:1": {}
  }
}
```

Specific version:
```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/rust:1": {
      "version": "1.92.0"
    }
  }
}
```

## Proxy Considerations

cargo and rustup respect the `HTTP_PROXY` and `HTTPS_PROXY` environment variables set by the proxy feature. The Squid whitelist must include:

- `static.rust-lang.org` - rustup toolchain/component downloads
- `.crates.io` - crates.io registry index (`index.crates.io`) and crate downloads (`static.crates.io`)
