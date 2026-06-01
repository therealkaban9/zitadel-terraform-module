# Vault and Zitadel API Integration

---

### Vault JWT auth setup (one-time, via vault CLI or terraform)

```bash
# Enable JWT auth method
vault auth enable jwt

# Configure OIDC Discovery for GitLab
vault write auth/jwt/config \
  oidc_discovery_url="https://gitlab.example.com" \
  bound_issuer="https://gitlab.example.com"

# Create role for the terraform pipeline
vault write auth/jwt/role/gitlab-terraform \
  role_type="jwt" \
  bound_claims_type="glob" \
  bound_claims='{"project_path": "my-infra/*", "ref_type": "branch"}' \
  user_claim="project_path" \
  policies="zitadel-terraform" \
  ttl="1h"
```

### Vault policy for terraform

```hcl
# policy: zitadel-terraform
# Allows terraform to read/write secrets and manage the KV engine

# Read/write client secrets
path "myenv/data/zitadel/internal-users/*" {
  capabilities = ["create", "read", "update", "delete", "list"]
}

# KV secret metadata
path "myenv/metadata/zitadel/internal-users/*" {
  capabilities = ["read", "list", "delete"]
}

# Token self-lookup (for zitadel provider if it uses Vault for SA JWT)
path "auth/token/lookup-self" {
  capabilities = ["read"]
}
```

### Terragrunt root.hcl with Vault auth

```hcl
# root.hcl — root terragrunt config
generate "provider_vault" {
  path      = "provider_vault.tf"
  if_exists = "overwrite_terragrunt"

  contents = <<-EOF
    provider "vault" {
      address = "${local.vault_addr}"
      # Token is passed via the VAULT_TOKEN env var (set in CI before_script)
      # Or via auth_login_jwt for OIDC auth
    }
  EOF
}
```

### Alternative: Vault AppRole auth (for non-GitLab environments)

```bash
# Enable AppRole
vault auth enable approle

# Create role
vault write auth/approle/role/terraform-zitadel \
  token_policies="zitadel-terraform" \
  token_ttl="1h" \
  token_max_ttl="2h"

# Get role_id and secret_id
vault read auth/approle/role/terraform-zitadel/role-id
vault write -f auth/approle/role/terraform-zitadel/secret-id
```

```hcl
provider "vault" {
  address = var.vault_addr
  auth_login_approle {
    role_id   = var.vault_role_id
    secret_id = var.vault_secret_id
  }
}
```

---

## Terraform Provider authentication to Zitadel

The provider supports several methods. Exactly one must be set:

| Attribute | When to use |
|---|---|
| `jwt_profile_file` | Path to a JSON file with RSA key — **recommended** |
| `jwt_profile_json` | Same JSON as a string — for CI without a file on disk |
| `access_token` | Personal Access Token — quick start / debugging |
| `system_api` | PEM key for System API — managing the instance |

### Required machine user permissions

`terraform-sa` must have:
- `ORG_OWNER` — manage projects, users, IdPs, org policies
- `IAM_OWNER` — manage IAM members, global instance settings

With `start-from-init`, the first org machine user gets `IAM_OWNER` automatically.
If created manually — assign via the UI:
- `Organization → Members → Add → terraform-sa → ORG_OWNER`
- `Instance → Members → Add → terraform-sa → IAM_OWNER`

---

### Method 1: JWT Profile File (recommended for local stand and production)

Zitadel UI → **Organization → Users (Service Users) → terraform-sa → Keys → New → JSON → Add** → download the file.

```bash
cp ~/Downloads/<key-id>.json ./terraform-sa.json
```

```hcl
provider "zitadel" {
  domain           = "localhost"
  port             = "8081"
  insecure         = true
  jwt_profile_file = "${path.module}/terraform-sa.json"
}
```

For production — store in Vault:

```bash
vault kv put myenv/zitadel/terraform-sa key="$(cat terraform-sa.json)"
```

Pass via `ZITADEL_JWT_PROFILE_JSON` in CI:

```bash
export ZITADEL_JWT_PROFILE_JSON=$(vault kv get -field=key myenv/zitadel/terraform-sa)
```

---

### Method 2: Personal Access Token

Zitadel UI → **Organization → Users (Service Users) → terraform-sa → Personal Access Tokens → New** → copy the token (shown only once).

```hcl
provider "zitadel" {
  domain       = "localhost"
  port         = "8081"
  insecure     = true
  access_token = "eyJ..."   # or env: ZITADEL_ACCESS_TOKEN
}
```

---
