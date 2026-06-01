# Zitadel — Local Development Stand

Local stand for developing and testing the terraform module.
Runs PostgreSQL + Zitadel + Vault in docker compose, managed via terragrunt.

## Quick start

```
make all
```

Step-by-step:

- `make up` — start docker compose and wait for Zitadel to be ready (healthcheck `/debug/healthz`, up to 120s)
- `make get-org-id` — copy `terraform-sa.json` from container, get org_id, write to `config.yaml`
- `make apply` — run `terragrunt apply` (reads `config.yaml`, creates resources in Zitadel and Vault)
- `make plan` — plan only, no apply
- `make destroy` — delete terraform resources
- `make reset` — `destroy` + `down` (full cleanup)
- `make down` — stop containers and remove volumes

Module configuration is edited in `config.yaml` — structure matches the module variables.

## Debug

Service access after `make up`:

- **Zitadel UI** — `http://localhost:8081/ui/console` → login: `admin` / password: `Password1!`
- **Zitadel API** — `http://localhost:8081` (OIDC discovery: `http://localhost:8081/.well-known/openid-configuration`)
- **Vault UI** — `http://localhost:8200/ui` → token: `local-dev-root-token`
- **Vault CLI** — `VAULT_ADDR=http://localhost:8200 VAULT_TOKEN=local-dev-root-token vault kv list local/zitadel/internal-users`
- **PostgreSQL** — `psql postgresql://zitadel:zitadel_local_password@localhost:5433/zitadel`
- **Zitadel logs** — `make logs-zitadel`
- **All logs** — `make logs`
