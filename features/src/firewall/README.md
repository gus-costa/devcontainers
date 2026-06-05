
# Firewall (firewall)

Enforces network isolation with iptables, blocking direct connections except to proxy.

## Example Usage

```json
"features": {
    "ghcr.io/gus-costa/devcontainers/features/firewall:1": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| proxyHost | Hostname of the proxy that outbound traffic is allowed to reach. | string | squid |
| proxyPort | Port of the proxy that outbound traffic is allowed to reach. | string | 3128 |
| bypassEndpoints | Comma-separated list of host:port endpoints to allow direct connections to, bypassing the proxy-only policy (e.g. mydb.proxy.rlwy.net:54321,cache.example.com:6379). | string | - |




---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/gus-costa/devcontainers/blob/main/features/src/firewall/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
