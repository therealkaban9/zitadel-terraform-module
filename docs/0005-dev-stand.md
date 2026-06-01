# Local Dev Stand

An isolated environment for developing and testing the Terraform module without a real cluster.

Runs PostgreSQL + Zitadel + Vault in docker compose, managed via Makefile + Terragrunt.

Path: `examples/terragrunt-local-stand/`

---

## Structure

```
examples/terragrunt-local-stand/
├── docker-compose.yml   # services: postgres + zitadel + vault + vault-init
├── Makefile             # orchestration: up/wait/apply/destroy/down/reset
├── terragrunt.hcl       # terragrunt config: providers + module source + inputs
├── config.yaml          # module configuration (read via yamldecode)
└── README.md            # quick-start instructions
```

---

## Docker compose services

| Service | Image | Port | Purpose |
|---|---|---|---|
| `postgres` | `postgres:16-alpine` | `5432` | Zitadel primary database |
| `zitadel` | `ghcr.io/zitadel/zitadel:latest` | `8080` | IAM server in `start-from-init` mode |
| `vault` | `hashicorp/vault:latest` | `8200` | Vault in dev mode (in-memory, fixed root token) |
| `vault-init` | `hashicorp/vault:latest` | — | Initializes KV engine on startup |

### Notes

**Zitadel `start-from-init`** — on first start it generates a Service Account (`terraform-sa.json`) for Terraform with IAM Owner permissions. This file is used as `jwt_profile_file` in the Zitadel provider.

**Vault dev-mode** — starts with a fixed `VAULT_DEV_ROOT_TOKEN_ID: "local-dev-root-token"`. Data is stored in-memory (not persisted across restarts).

**vault-init** — a separate container that enables the KV v2 engine `local/` in Vault. Runs once on `docker compose up`, depends on the vault healthcheck.

---

## Command reference

### Full start from scratch

```bash
make all
# Equivalent to: make up → make wait → make get-org-id → make apply
```

### Step-by-step startup

```bash
# 1. Start containers
make up

# 2. Get org_id and write to config.yaml
make get-org-id

# 3. Deploy terraform resources
make apply
```

### Development

```bash
# Preview plan only (no apply)
make plan

# Re-apply changes
make apply

# Remove terraform resources (containers remain)
make destroy
```

### Full cleanup

```bash
# Remove terraform resources + stop containers
make reset

# Or just stop containers (no destroy)
make down
```

### Logs

```bash
make logs            # all service logs
make logs-zitadel    # Zitadel logs only
```

---

## Service access

| Service | URL | Credentials |
|---|---|---|
| Zitadel UI | `http://localhost:8080/ui/console` | login: `admin` / password: `Password1!` |
| Zitadel API | `http://localhost:8080` | JWT Profile: `./terraform-sa.json` |
| OIDC Discovery | `http://localhost:8080/.well-known/openid-configuration` | — |
| Vault UI | `http://localhost:8200/ui` | token: `local-dev-root-token` |
| PostgreSQL | `postgresql://zitadel:zitadel_local_password@localhost:5432/zitadel` | — |

### Vault CLI

```bash
export VAULT_ADDR=http://localhost:8200
export VAULT_TOKEN=local-dev-root-token

# List created secrets
vault kv list local/zitadel/internal-users

# Read a specific secret
vault kv get local/zitadel/internal-users/my-service-account/client-secret
```

### Zitadel API

```bash
# OIDC Discovery
curl http://localhost:8080/.well-known/openid-configuration | jq .

# Get token (client credentials)
curl -X POST http://localhost:8080/oauth/v2/token \
  -d "grant_type=client_credentials" \
  -d "client_id=<CLIENT_ID>" \
  -d "client_secret=<CLIENT_SECRET>" \
  -d "scope=openid"
```

---

## Terragrunt.hcl configuration

```hcl
locals {
  config = yamldecode(file("${get_terragrunt_dir()}/config.yaml"))
}

# Zitadel provider: localhost without TLS
generate "provider_zitadel" {
  contents = <<-EOF
    provider "zitadel" {
      domain           = "localhost"
      port             = "8080"
      insecure         = true
      jwt_profile_file = "${get_terragrunt_dir()}/terraform-sa.json"
    }
  EOF
}

# Vault provider: dev mode with root token
generate "provider_vault" {
  contents = <<-EOF
    provider "vault" {
      address = "http://localhost:8200"
      token   = "local-dev-root-token"
    }
  EOF
}

terraform {
  source = "${get_terragrunt_dir()}/../../module"
}

inputs = {
  org_id          = local.config.org_id
  vault_base_path = local.config.vault_base_path
  projects        = local.config.projects
  machine_users   = local.config.machine_users
  # ... other inputs from config.yaml
}
```

---

## Local run dependencies

- `docker` + `docker compose` v2
- `terragrunt >= 0.50` + `terraform >= 1.5.7`
- `make`
- `curl` (for healthcheck in `wait`)
- `python3` (for JSON parsing in `get-org-id`)

---

## Changing the configuration

All module configuration is defined in `config.yaml`. The structure matches the module variables — see [0002-config.md](0002-config.md) for a full description of each key.

After changing `config.yaml`:

```bash
make plan    # preview what will change
make apply   # apply the changes
```

---

## Troubleshooting

**Zitadel did not start within 120 seconds:**
```bash
make logs-zitadel   # inspect logs
```
Verify that postgres is ready before zitadel starts (healthcheck + `depends_on` are configured).

**`terraform-sa.json` not created:**
```bash
# The file is created by Zitadel at start-from-init. Check logs:
make logs-zitadel | grep -i "terraform-sa"
# Copy manually from the container:
docker compose cp zitadel:/etc/zitadel/terraform-sa.json ./terraform-sa.json
```

**Vault secrets not created:**
```bash
# Check that the KV engine exists:
VAULT_ADDR=http://localhost:8200 VAULT_TOKEN=local-dev-root-token vault secrets list
# If the "local/" engine is missing — restart vault-init:
docker compose restart vault-init
```

**`org_id` not retrieved automatically:**
```bash
# Run manually:
make get-org-id
# Or find in Zitadel UI: Settings → Organization → Organization ID
```

**Rebuild from scratch:**
```bash
make reset   # destroy + down (removes all data)
make all     # bring up again
```
