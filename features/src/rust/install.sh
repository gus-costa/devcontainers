#!/bin/bash
# Rust Feature Install Script
# Installs Rust toolchain via rustup plus native build dependencies.
# See: specs/feature-rust.md

set -e

# Error handler to provide context when installation fails
# Displays feature name, failed line number, and command for easier debugging
trap 'echo "Error: Rust feature installation failed at line $LINENO: $BASH_COMMAND" >&2; exit 1' ERR

# Install required dependencies if not already present
PACKAGES_TO_INSTALL=()

if ! command -v curl &> /dev/null; then
    PACKAGES_TO_INSTALL+=(curl)
fi

# ca-certificates is harder to check, but we can check if the cert directory exists
if [ ! -d "/etc/ssl/certs" ] || [ -z "$(ls -A /etc/ssl/certs)" ]; then
    PACKAGES_TO_INSTALL+=(ca-certificates)
fi

# Native build dependencies commonly required by Rust workspaces:
# - build-essential: C compiler and linker used by rustc and -sys crates
# - pkg-config: locates system libraries for -sys crates
# - cmake: required by crates such as aws-lc-sys
# - protobuf-compiler: protoc for prost/tonic proto codegen
if ! command -v cc &> /dev/null; then
    PACKAGES_TO_INSTALL+=(build-essential)
fi

if ! command -v pkg-config &> /dev/null; then
    PACKAGES_TO_INSTALL+=(pkg-config)
fi

if ! command -v cmake &> /dev/null; then
    PACKAGES_TO_INSTALL+=(cmake)
fi

if ! command -v protoc &> /dev/null; then
    PACKAGES_TO_INSTALL+=(protobuf-compiler)
fi

# Only run apt-get if we have packages to install
if [ ${#PACKAGES_TO_INSTALL[@]} -gt 0 ]; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y --no-install-recommends "${PACKAGES_TO_INSTALL[@]}"
    apt-get clean
    rm -rf /var/lib/apt/lists/*
fi

# Feature option: default toolchain (default: stable)
VERSION="${VERSION:-stable}"

echo "Installing Rust (${VERSION})..."

# Install rustup as the non-root user so toolchains live in ~/.rustup and
# cargo data in ~/.cargo. Download-then-execute for visibility.
# Note: Using 'su -' for login shell to ensure full environment initialization
su - ${_REMOTE_USER} <<EOSU
curl -LsSf https://sh.rustup.rs -o /tmp/rustup-init.sh

sh /tmp/rustup-init.sh -y --no-modify-path --default-toolchain ${VERSION} --profile default

rm /tmp/rustup-init.sh

# Verify installation
echo "\$(\$HOME/.cargo/bin/rustc --version) installed successfully"
echo "\$(\$HOME/.cargo/bin/cargo --version) installed successfully"
EOSU

# Add the user's cargo bin dir to the path
echo 'export PATH=$HOME/.cargo/bin:$PATH' > /etc/profile.d/rust.sh
mkdir -p /etc/zsh
echo 'export PATH=$HOME/.cargo/bin:$PATH' >> /etc/zsh/zshenv

# Verify native build dependencies
echo "$(protoc --version) installed successfully"
echo "cmake $(cmake --version | head -1 | cut -d' ' -f3) installed successfully"
