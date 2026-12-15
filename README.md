# https-proxy-fly

Lightweight HTTPS forward proxy on Fly.io using tinyproxy.
Useful as `HTTPS_PROXY` to route traffic through a different
egress IP/region.

## Architecture

```text
Client (HTTPS_PROXY=https://user:pass@proxy.klutchell.dev:443)
  → Fly.io edge (TLS termination, port 443)
    → tinyproxy :8888 (BasicAuth + IP allowlist)
      → CONNECT tunnel to destination
```

## Environment Variables

| Variable | Source | Description |
| -------- | ------ | ----------- |
| `PROXY_USER` | `fly secrets` | Basic auth username |
| `PROXY_PASS` | `fly secrets` | Basic auth password |
| `ALLOWED_IPS` | `fly secrets` | Comma-separated IP allowlist |
| `LOG_LEVEL` | `fly.toml [env]` | tinyproxy log level (default: `Connect`) |

The proxy refuses to start unless both `PROXY_USER` and `PROXY_PASS` are set,
and each uses only `A-Z a-z 0-9 . _ ~ -`.

## Deploy

`fly.toml` names the app (`billowing-sea-889`) and its region (`iad`). The
first deploy of the app was:

```sh
fly apps create billowing-sea-889
fly secrets set PROXY_USER=myuser PROXY_PASS=mypass
fly deploy
# Decline dedicated IPs when prompted, then allocate shared IPs:
fly ips allocate-v4 --shared
fly ips allocate-v6
# Fly creates 2 machines by default for HA; scale to 1 if not needed:
fly scale count 1
```

## Custom domain

The proxy serves `proxy.klutchell.dev`. The `tls` handler on port 443 needs a
Fly certificate for that name:

```sh
fly certs add proxy.klutchell.dev
fly ips list
```

Point an `A` record at the shared IPv4 and an `AAAA` record at the IPv6 from
`fly ips list`. Fly validates the certificate through the `AAAA` record. Then
check the status until it shows the certificate as issued:

```sh
fly certs check proxy.klutchell.dev
```

See [Custom domains](https://fly.io/docs/networking/custom-domain/).

## Continuous deployment

`.github/workflows/fly.yml` deploys when a push to `main` changes the app, and
on demand from the Actions tab. After the deploy, it sends a `CONNECT` without
credentials to `proxy.klutchell.dev:443` and expects a `407`. CI never holds
the proxy credentials, and the check fails if `ALLOWED_IPS` rejects the
runner.

It needs an app-scoped deploy token as the `FLY_API_TOKEN` secret of a
`production` environment that only `main` can deploy to. A run on any other
branch never sees the token:

```sh
ENV='repos/{owner}/{repo}/environments/production'
gh api -X PUT "$ENV" \
  -F 'deployment_branch_policy[protected_branches]=false' \
  -F 'deployment_branch_policy[custom_branch_policies]=true'
gh api -X POST "$ENV/deployment-branch-policies" -f name=main -f type=branch
fly tokens create deploy --name github-actions --expiry 8760h |
  gh secret set FLY_API_TOKEN --env production
```

The token expires after a year. To rotate it, run the same command again, then
revoke the old token with `fly tokens list` and `fly tokens revoke <id>`.

Renovate bumps the `alpine` base image and the workflow's actions and `flyctl`.
It never automerges those updates, because a merge deploys the public proxy.

## Test

### Local

```sh
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit
```

### Remote

```sh
curl -sf --proxy https://user:pass@proxy.klutchell.dev:443 https://httpbin.org/ip
```

## Usage

Set `HTTPS_PROXY` on your remote application to route outbound
HTTPS traffic through the proxy:

```sh
HTTPS_PROXY=https://user:pass@proxy.klutchell.dev:443
```

Most HTTP clients (curl, Python requests, Node.js, etc.) respect
this variable automatically. Some applications may use
`https_proxy` (lowercase) instead.

## Cost

With `auto_stop_machines = 'suspend'` and a shared IPv4, the
machine suspends when idle and only runs while handling traffic.

| Component | Cost |
| --------- | ---- |
| Shared IPv4 + IPv6 | Free |
| VM (suspended) | ~$0.15/GB/mo rootfs |
| VM (running) | ~$2.32/mo if 24/7 |

Typical cost for intermittent traffic: **under $1/mo**.

## Development

```sh
nix develop  # provides flyctl
```
