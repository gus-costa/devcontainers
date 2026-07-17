#!/bin/bash
# Rust Feature Test Suite - Pinned Version Scenario
# Tests the Rust feature with a pinned toolchain version (1.92.0)
# See: specs/feature-rust.md

set -e

# Import test library bundled with the devcontainer CLI
# Provides the 'check' and 'reportResults' commands.
source dev-container-features-test-lib

check "rustc-installed" rustc --version

# Verify pinned version (1.92.0)
# See: specs/feature-rust.md#options
RUSTC_VERSION=$(rustc --version)
check "rustc-version-1.92.0" bash -c "echo '$RUSTC_VERSION' | grep '1\.92\.0'"

# Report results
reportResults
