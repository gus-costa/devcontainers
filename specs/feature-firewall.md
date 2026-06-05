# Firewall Feature Specification

## Location

`features/firewall/`

## Structure

```
features/firewall/
├── devcontainer-feature.json
├── init-firewall.sh
└── install.sh
```

## Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `proxyHost` | string | `squid` | Hostname of the proxy that outbound traffic is allowed to reach. |
| `proxyPort` | string | `3128` | Port of the proxy that outbound traffic is allowed to reach. |
| `bypassEndpoints` | string | `""` | Comma-separated list of `host:port` endpoints to allow direct connections to, bypassing the proxy-only policy. |

## Purpose

Enforces network isolation by blocking all outbound traffic except to the configured proxy. This prevents bypass via direct connections or tools that ignore proxy settings.

The firewall is self-contained: it owns its proxy target (via the `proxyHost`/`proxyPort` options) and initializes itself at container start. It does not depend on the proxy feature, though the two are commonly combined.

## Installation

Installs networking and firewall packages:
- iptables
- ipset
- iproute2
- dnsutils

Copies the `init-firewall.sh` script to `/usr/local/bin/` and configures passwordless sudo access for the non-root user to run it.

Writes the proxy target (from the `proxyHost`/`proxyPort` options) and the bypass endpoints (from the `bypassEndpoints` option) to `/etc/firewall.env`, which the initialization script sources at runtime. This keeps the firewall independent of the proxy feature.

## Firewall Initialization

The `init-firewall.sh` script is executed at container startup via the firewall feature's own `postStartCommand` (`sudo -E /usr/local/bin/init-firewall.sh`). It reads its proxy target from `/etc/firewall.env`; if the proxy feature is also installed, its `PROXY_HOST`/`PROXY_PORT` environment variables take precedence. It orchestrates the firewall setup as follows:

1.  **Preserves Docker DNS:** Before flushing any rules, it saves the existing Docker DNS `iptables` rules.
2.  **Flushes Rules:** It flushes all existing `iptables` rules to ensure a clean state.
3.  **Restores Docker DNS:** It restores the previously saved Docker DNS rules, ensuring that the container can still resolve internal hostnames.
4.  **Default Drop Policy:** Sets the default policy for `INPUT`, `FORWARD`, and `OUTPUT` chains to `DROP`, blocking all traffic by default.
5.  **Allows Loopback:** Allows all traffic on the loopback interface (`lo`), which is essential for local services.
6.  **Allows Established Connections:** Allows `ESTABLISHED` and `RELATED` connections, which is necessary for receiving responses to outbound connections.
7.  **Allows Proxy:** Resolves the IP address of the configured proxy hostname and allows outbound connections to it on the configured port.
8.  **Allows Bypass Endpoints:** For each `host:port` entry in the `bypassEndpoints` option, resolves the host and adds an `ACCEPT` rule permitting direct outbound connections to it. See: [Bypass Endpoints](#bypass-endpoints).
9.  **Verification:** Performs connectivity tests to verify that direct connections are blocked and that connections through the proxy are successful.
10. **Error Handling:** The script will exit with an error if the proxy hostname or any bypass host cannot be resolved.

## Bypass Endpoints

Some services cannot be reached through the HTTP proxy — for example database or cache endpoints that speak non-HTTP protocols. The `bypassEndpoints` option allows direct outbound connections to specific `host:port` endpoints.

The option takes a comma-separated list of `host:port` entries, written to `/etc/firewall.env` as `FIREWALL_BYPASS_ENDPOINTS` at install time. At container start, `init-firewall.sh` processes each entry:

1. Validates the entry has the `host:port` shape.
2. Resolves the host to an IP address via `getent hosts`.
3. Adds an `iptables` `ACCEPT` rule allowing direct outbound TCP traffic to that IP on the given port.

The script exits with an error if an entry is malformed or its host cannot be resolved. When the option is empty (the default), no bypass rules are added and the firewall allows only the proxy.

Example:

```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/firewall:1": {
      "bypassEndpoints": "mydb.proxy.rlwy.net:54321,cache.example.com:6379"
    }
  }
}
```

## Required Capabilities

- `NET_ADMIN` - Required for iptables manipulation.
- `NET_RAW` - Required for raw socket access.

## Dependencies

Configured to install after language runtime and CLI features (Python, Node.js, Claude, Puppeteer, GitHub) to ensure they can download dependencies during build without firewall interference.

This feature is self-contained and has no dependency on the proxy feature. It is commonly combined with the proxy feature for complete network isolation, but either can be used independently.

## Verification

After the container starts, you can verify that the firewall is working correctly:

**Should fail (direct connection):**
```bash
curl --noproxy '*' --connect-timeout 3 https://github.com
```

**Should succeed (via proxy):**
```bash
curl --connect-timeout 3 https://github.com
```

## Usage

```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/firewall:1": {}
  }
}
```

Typically used together with the proxy feature for complete network isolation.
