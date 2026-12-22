<p align="center">
  <img src="web/public/favicon.svg" width="56" height="56" alt="envp">
</p>

<h1 align="center">envp</h1>

<p align="center">
  Securely share your .env<br>
  Encrypt with the browser, and share a link with a key the server never sees.
</p>

<p align="center">
  <a href="https://envp.dylanferguson.co">envp.dylanferguson.co</a>
</p>

<p align="center">
  <img src="docs/screenshot.png" alt="envp" width="640">
</p>

## Run locally

Install [mise](https://mise.jdx.dev/), then install the toolchain and start the UI and API:

```bash
mise install
mise run dev
```

UI on [http://127.0.0.1:5173](http://127.0.0.1:5173), API on `:8080`. This talks to Go directly and has no per-IP cap. `mise tasks` lists the available tasks: `check` (lint, including shellcheck and zizmor on the GitHub Actions workflows), `unit-tests`, `e2e-tests`, `smoke-tests`, `fuzz-tests`, `build-api` and `build-images`. `fuzz-tests` runs [Bombadil](https://github.com/antithesishq/bombadil) against the UI from `mise run dev` for two minutes, or with the flags you pass, such as `mise run fuzz-tests -- --time-limit 10m`. It needs Chrome installed. `mise install` also configures git to run `mise run check` as a pre-commit hook via `.githooks/`.

## Containers

```bash
mise run compose-up
```

Docker Compose builds both images (`deploy/envp.Dockerfile` and `deploy/nginx.Dockerfile`) as `envp:local` and `envp-nginx:local` and starts them together.

App on [http://127.0.0.1:8080](http://127.0.0.1:8080). nginx serves the UI, rate-limits creates and reads, and proxies `/api` to Go on loopback `:8081`. SQLite lives on the named `envp-data` volume.

| Variable         | Default                                   |
| ---------------- | ----------------------------------------- |
| `PORT`           | `8080` (`8081` behind nginx)              |
| `LISTEN_HOST`    | all interfaces (`127.0.0.1` behind nginx) |
| `INTERNAL_PORT`  | `9090` (`/health`, `/metrics`)            |
| `DB_PATH`        | `./data/shares.db`                        |
| `PUBLIC_ORIGIN`  | derived from request                      |
| `X_ORIGIN_TOKEN` | `envp-dev-token` (compose) / fly secret   |

## Production

nginx requires an `X-Origin-Token` header that only Cloudflare sets (exiting at boot if unset), returns 403 for `*.fly.dev`, and rate-limits on `CF-Connecting-IP` (falling back to `Fly-Client-IP` and the socket peer).

Wire the edge token — both values must match:

```bash
fly secrets set X_ORIGIN_TOKEN=$(openssl rand -hex 24) -a envp
```

```bash
cf rulesets create --zone dylanferguson.co --body '{
  "name": "envp origin token",
  "kind": "zone",
  "phase": "http_request_late_transform",
  "rules": [{
    "description": "Set X-Origin-Token for envp",
    "expression": "http.host eq \"envp.dylanferguson.co\"",
    "action": "rewrite",
    "action_parameters": {"headers": {"X-Origin-Token": {"operation": "set", "value": "<same value>"}}},
    "enabled": true
  }]
}'
```
