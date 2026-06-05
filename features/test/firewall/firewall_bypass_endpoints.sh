#!/bin/bash
# Firewall Feature Test Suite - Bypass Endpoints
# Tests the firewall's bypassEndpoints option.
# See: specs/feature-firewall.md#bypass-endpoints
# Scenario: features/test/firewall/scenarios.json

set -e

# Import test library bundled with the devcontainer CLI
# Provides the 'check' and 'reportResults' commands.
source dev-container-features-test-lib

# =============================================================================
# Test Bypass Configuration
# See: specs/feature-firewall.md#installation
# =============================================================================

# Verify the configured bypass endpoints are recorded in /etc/firewall.env
# See: specs/feature-firewall.md#bypass-endpoints
check "bypass-env-has-railway-endpoint" grep -q "mydb.proxy.rlwy.net:54321" /etc/firewall.env
check "bypass-env-has-cache-endpoint" grep -q "cache.example.com:6379" /etc/firewall.env

# Verify init-firewall.sh consumes the bypass list
# See: specs/feature-firewall.md#bypass-endpoints
check "init-firewall-reads-bypass-endpoints" grep -q "FIREWALL_BYPASS_ENDPOINTS" /usr/local/bin/init-firewall.sh

# =============================================================================
# Test Runtime Bypass Rules
# See: specs/feature-firewall.md#bypass-endpoints
# These assume the firewall has initialized via postStartCommand.
# =============================================================================

# Verify an ACCEPT rule exists for a bypass port (direct connection allowed)
# See: specs/feature-firewall.md#bypass-endpoints
check "firewall-allows-bypass-port" bash -c "iptables -L OUTPUT -n | grep -q 'tcp dpt:54321'"

# Report results
reportResults
