#!/bin/bash
# Puppeteer Feature Install Script
# Installs Chromium and system dependencies for headless browser automation.
# See: specs/feature-puppeteer.md

set -e

# Error handler to provide context when installation fails
# Displays feature name, failed line number, and command for easier debugging
# See: specs/feature-puppeteer.md for installation details
trap 'echo "Error: Puppeteer feature installation failed at line $LINENO: $BASH_COMMAND" >&2; exit 1' ERR

echo "Installing Chromium and Puppeteer dependencies..."

# Update package lists first
apt-get update

# Determine correct chromium package name (debian uses 'chromium', ubuntu uses 'chromium-browser')
# Use apt-cache policy to check if package is actually installable (has a non-empty candidate)
if apt-cache policy chromium 2>/dev/null | grep -E "Candidate:.*[0-9]" | grep -qv "(none)"; then
    CHROMIUM_PKG="chromium"
elif apt-cache policy chromium-browser 2>/dev/null | grep -E "Candidate:.*[0-9]" | grep -qv "(none)"; then
    CHROMIUM_PKG="chromium-browser"
else
    echo "Error: Chromium package not found in repositories" >&2
    exit 1
fi

# Install Chromium and required system libraries
# See: specs/feature-puppeteer.md#system-dependencies
apt-get install -y --no-install-recommends \
    $CHROMIUM_PKG \
    libnss3 \
    libatk-bridge2.0-0 \
    libdrm2 \
    libxkbcommon0 \
    libgbm1 \
    libasound2 \
    libxss1 \
    libgtk-3-0

# Install fonts for international text rendering
# See: specs/feature-puppeteer.md#system-dependencies
apt-get install -y --no-install-recommends \
    fonts-ipafont-gothic \
    fonts-wqy-zenhei \
    fonts-thai-tlwg \
    fonts-kacst \
    fonts-freefont-ttf

apt-get install -y --no-install-recommends \
    git

# Clean up
apt-get clean
rm -rf /var/lib/apt/lists/*

PUPPETEER_MCP_DIR=/opt/puppeteer-mcp

TMP_DIR=/tmp/puppeteer-install
mkdir -p $TMP_DIR
cd $TMP_DIR
git clone --filter=blob:none --no-checkout https://github.com/modelcontextprotocol/servers-archived
cd servers-archived
git sparse-checkout set src/puppeteer tsconfig.json
git checkout main
cp -r src/puppeteer ${PUPPETEER_MCP_DIR}
cp tsconfig.json ${PUPPETEER_MCP_DIR}/tsconfig-root.json
cd ${PUPPETEER_MCP_DIR}
rm -rf $TMP_DIR
sed -i 's/..\/..\/tsconfig/.\/tsconfig-root/g' tsconfig.json
npm install

# Configure Puppeteer as a managed MCP server for Claude Code
MANAGED_MCP_DIR="/etc/claude-code"
MANAGED_MCP_FILE="${MANAGED_MCP_DIR}/managed-mcp.json"
mkdir -p "${MANAGED_MCP_DIR}"

if [ -f "${MANAGED_MCP_FILE}" ]; then
    # Merge puppeteer server into existing configuration
    TMP_FILE=$(mktemp)
    node -e "
const fs = require('fs');
const config = JSON.parse(fs.readFileSync('${MANAGED_MCP_FILE}', 'utf8'));
config.mcpServers = config.mcpServers || {};
config.mcpServers.puppeteer = {
  type: 'stdio',
  command: 'node',
  args: ['${PUPPETEER_MCP_DIR}/dist/index.js'],
  env: { PUPPETEER_LAUNCH_OPTIONS: JSON.stringify({ headless: true, args: ['--no-sandbox'] }), 'ALLOW_DANGEROUS': 'true'}
};
fs.writeFileSync('${TMP_FILE}', JSON.stringify(config, null, 2));
"
    mv "${TMP_FILE}" "${MANAGED_MCP_FILE}"
else
    cat > "${MANAGED_MCP_FILE}" <<MCPEOF
{
  "mcpServers": {
    "puppeteer": {
      "type": "stdio",
      "command": "node",
      "args": ["${PUPPETEER_MCP_DIR}/dist/index.js"],
      "env": {
        "PUPPETEER_LAUNCH_OPTIONS": "{ \"headless\": true, \"args\": [\"--no-sandbox\"] }",
        "ALLOW_DANGEROUS": "true"
      }
    }
  }
}
MCPEOF
fi

echo "Claude Code managed MCP configuration written to ${MANAGED_MCP_FILE}"

# Verify installation
echo "Chromium $($CHROMIUM_PKG --version) installed successfully"
