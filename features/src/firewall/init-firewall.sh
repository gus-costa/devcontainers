#!/bin/bash
# Firewall Initialization Script
# See: specs/base-template.md#firewall-script
#
# Purpose: Enforce network isolation by blocking all outbound traffic except
# to the Squid proxy. This prevents bypass via direct connections or tools
# that ignore proxy settings.
#
# Security Model: See specs/architecture.md#security-model

set -e

# =============================================================================
# Configuration
# The firewall owns its proxy target via /etc/firewall.env, written from the
# feature's options at install time. This keeps the firewall self-contained and
# independent of the proxy feature. If the proxy feature is also installed, its
# PROXY_HOST/PROXY_PORT env vars are honored as an override.
# See: specs/feature-firewall.md
# =============================================================================

# Load firewall-owned defaults (written by install.sh from feature options).
if [ -f /etc/firewall.env ]; then
    . /etc/firewall.env
fi

# Precedence: proxy feature env vars > firewall option defaults > hardcoded fallback.
SQUID_HOST="${PROXY_HOST:-${FIREWALL_PROXY_HOST:-squid}}"
SQUID_PORT="${PROXY_PORT:-${FIREWALL_PROXY_PORT:-3128}}"
TEST_DOMAIN="github.com"

echo "=== Initializing Firewall ==="

# =============================================================================
# Step 1: Flush Existing Rules
# Preserves Docker DNS functionality
# =============================================================================

echo "Flushing existing iptables rules..."

# 1. Extract Docker DNS info BEFORE any flushing
DOCKER_DNS_RULES=$(iptables-save -t nat | grep "127\.0\.0\.11" || true)

# 2. Flush all existing rules to start from a clean state.
echo "Flushing all existing iptables rules..."
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -t mangle -F
iptables -t mangle -X

# 3. Selectively restore ONLY internal Docker DNS resolution
if [ -n "$DOCKER_DNS_RULES" ]; then
    echo "Restoring Docker DNS rules..."
    iptables -t nat -N DOCKER_OUTPUT 2>/dev/null || true
    iptables -t nat -N DOCKER_POSTROUTING 2>/dev/null || true
    echo "$DOCKER_DNS_RULES" | xargs -L 1 iptables -t nat
else
    echo "No Docker DNS rules to restore"
fi

# =============================================================================
# Step 2: Set Default Policy to DROP
# All traffic blocked by default
# =============================================================================

echo "Setting default OUTPUT policy to DROP..."
iptables -P INPUT   DROP
iptables -P FORWARD DROP
iptables -P OUTPUT  DROP

# =============================================================================
# Step 3: Allow Loopback Traffic
# Required for local services
# =============================================================================

echo "Allowing loopback traffic..."
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A INPUT -i lo -j ACCEPT

# =============================================================================
# Step 4: Allow Established Connections
# Required for response packets
# =============================================================================

echo "Allowing established connections..."
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# =============================================================================
# Step 6: Resolve Squid IP and Allow Connections
# Only traffic to Squid proxy is permitted
# =============================================================================

echo "Resolving Squid proxy IP..."
SQUID_IP=$(getent hosts ${SQUID_HOST} | awk '{ print $1 }')

if [ -z "$SQUID_IP" ]; then
    echo "ERROR: Could not resolve Squid host '${SQUID_HOST}'"
    echo "Make sure the Squid proxy container is running:"
    echo "  docker compose -f squid/docker-compose.yml up -d"
    exit 1
fi

echo "Squid IP: ${SQUID_IP}"
echo "Allowing connections to Squid proxy..."
iptables -A OUTPUT -p tcp -d ${SQUID_IP} --dport ${SQUID_PORT} -j ACCEPT

# =============================================================================
# Step 6b: Allow Direct Bypass Endpoints
# Endpoints from the firewall feature's bypassEndpoints option are allowed
# direct outbound connections, bypassing the proxy-only policy. The list is
# read from /etc/firewall.env as FIREWALL_BYPASS_ENDPOINTS, a comma-separated
# list of host:port entries (sourced at the top of this script).
# See: specs/feature-firewall.md#bypass-endpoints
# =============================================================================

if [ -n "${FIREWALL_BYPASS_ENDPOINTS:-}" ]; then
    echo "Configuring firewall bypass endpoints..."
    # Split the comma-separated list and process each host:port entry.
    IFS=',' read -ra BYPASS_ENTRIES <<< "${FIREWALL_BYPASS_ENDPOINTS}"
    for ENTRY in "${BYPASS_ENTRIES[@]}"; do
        # Trim surrounding whitespace.
        ENTRY="$(echo "${ENTRY}" | xargs)"
        [ -z "${ENTRY}" ] && continue

        BYPASS_HOST="${ENTRY%:*}"
        BYPASS_PORT="${ENTRY##*:}"

        if [ -z "${BYPASS_HOST}" ] || [ -z "${BYPASS_PORT}" ] || [ "${BYPASS_HOST}" = "${ENTRY}" ]; then
            echo "ERROR: Invalid bypass endpoint '${ENTRY}' (expected host:port)"
            exit 1
        fi

        echo "Resolving bypass host '${BYPASS_HOST}'..."
        BYPASS_IP=$(getent hosts "${BYPASS_HOST}" | awk '{ print $1 }' || true)

        if [ -z "${BYPASS_IP}" ]; then
            echo "ERROR: Could not resolve bypass host '${BYPASS_HOST}'"
            exit 1
        fi

        echo "Allowing direct connection to ${BYPASS_HOST} (${BYPASS_IP}:${BYPASS_PORT})..."
        iptables -A OUTPUT -p tcp -d "${BYPASS_IP}" --dport "${BYPASS_PORT}" -j ACCEPT
    done
fi

# --- Wait for the proxy to be ready ---
# echo "Waiting for squid-proxy to become available..."
# while ! (</dev/tcp/squid-proxy/3128) &>/dev/null; do
#   sleep 1 # wait for 1 second before checking again
# done
# echo "Proxy is ready."

# =============================================================================
# Step 7: Verify Firewall Configuration
# =============================================================================

echo ""
echo "=== Verifying Firewall Configuration ==="

# Test 1: Direct connection should be blocked
echo -n "Testing direct connection (should fail)... "
if curl --noproxy '*' --connect-timeout 3 -s "https://${TEST_DOMAIN}" > /dev/null 2>&1; then
    echo "FAILED - Direct connections are NOT blocked!"
    exit 1
else
    echo "OK (blocked as expected)"
fi

# Test 2: Proxy connection should work
echo -n "Testing proxy connection (should succeed)... "
if curl --connect-timeout 10 -s "https://${TEST_DOMAIN}" > /dev/null 2>&1; then
    echo "OK"
else
    echo "FAILED - Proxy connections are not working!"
    echo "Check Squid proxy logs: docker logs devcontainer-squid"
    exit 1
fi

echo ""
echo "=== Firewall Initialized Successfully ==="
echo "All outbound traffic is now routed through Squid proxy at ${SQUID_IP}:${SQUID_PORT}"
