# Proxy Feature Specification

## Location

`features/proxy/`

## Structure

```
features/proxy/
├── devcontainer-feature.json
└── install.sh
```

## Options

None.

## Purpose

Configures the container to route all HTTP/HTTPS traffic through an HTTP proxy by setting standard proxy environment variables. This feature handles routing only; network restriction (blocking direct connections) is owned by the separate firewall feature.

## Environment Variables

Sets proxy environment variables (both uppercase and lowercase for compatibility):

| Variable | Value |
|----------|-------|
| `HTTP_PROXY` / `http_proxy` | `http://squid:3128` |
| `HTTPS_PROXY` / `https_proxy` | `http://squid:3128` |
| `NO_PROXY` / `no_proxy` | `localhost,127.0.0.1` |

## Dependencies

None. This feature is self-contained and only sets environment variables.

For complete network isolation, combine it with the firewall feature, which blocks direct connections and allows traffic only to the proxy. The features are independent and either can be used on its own.

## Usage

```json
{
  "features": {
    "ghcr.io/gus-costa/devcontainers/features/proxy:1": {}
  }
}
```

## Network Requirements

The container must be connected to the `devcontainer-proxy` Docker network where the Squid proxy container is running.
