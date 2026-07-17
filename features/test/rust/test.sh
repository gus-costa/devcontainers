#!/bin/bash
# Rust Feature Test Suite - Default Configuration
# Tests the Rust feature with default options (stable toolchain)
# See: specs/feature-rust.md

set -e

# Import test library bundled with the devcontainer CLI
# Provides the 'check' and 'reportResults' commands.
source dev-container-features-test-lib

# =============================================================================
# Test Rust Installation
# See: specs/feature-rust.md#installation
# =============================================================================

check "rustc-installed" rustc --version
check "cargo-installed" cargo --version
check "rustup-installed" rustup --version

# Default toolchain should be stable
# See: specs/feature-rust.md#options
check "default-toolchain-stable" bash -c "rustup show active-toolchain | grep stable"

# rustfmt and clippy are included in the default profile
check "rustfmt-installed" cargo fmt --version
check "clippy-installed" cargo clippy --version

# =============================================================================
# Test Native Build Dependencies
# See: specs/feature-rust.md#installation
# =============================================================================

check "cc-installed" cc --version
check "pkg-config-installed" pkg-config --version
check "cmake-installed" cmake --version
check "protoc-installed" protoc --version

# =============================================================================
# Test Cargo Functionality
# =============================================================================

# Build and run a hello-world project (no dependencies, works offline)
check "cargo-build-run" bash -c "cd \$(mktemp -d) && cargo init --name hello . && cargo run --quiet | grep 'Hello, world!'"

# Report results
reportResults
