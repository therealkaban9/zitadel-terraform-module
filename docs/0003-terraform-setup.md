# Terraform Module Setup

Module structure, variables, resources, and Vault integration.

---

## Module structure

```
zitadel/
├── docs/
│   ├── README.md                   # documentation index
│   ├── 0001-terraform-provider.md  # provider entity table
│   ├── 0002-config.md              # config.yaml specification
│   ├── 0003-terraform-setup.md     # this file
│   ├── 0004-integration.md         # Vault + GitLab CI integration
│   └── 0005-dev-stand.md           # local dev stand
├── module/
│   ├── versions.tf                 # required_providers: zitadel + vault
│   ├── variables_org.tf            # org_id / org_name (mutually exclusive), vault_base_path
│   ├── variables_projects.tf       # projects (roles + applications) + project_grants with validation
│   ├── variables_users.tf          # machine_users with vault and authorizations
│   ├── variables_actions.tf        # actions (JS) + flows (triggers)
│   ├── variables_members.tf        # org_members + iam_members
│   ├── variables_policies.tf       # login_policy + password_complexity + message_texts
│   ├── outputs.tf                  # project_ids, machine_user_ids, application_ids, vault_paths
│   ├── org.tf                      # zitadel_org (if org_name) + local.org_id
│   ├── projects.tf                 # zitadel_project + zitadel_project_role
│   ├── applications.tf             # zitadel_application_oidc
│   ├── users.tf                    # zitadel_machine_user + zitadel_user_grant + vault_generic_secret
│   ├── actions.tf                  # zitadel_action + zitadel_trigger_actions
│   ├── members.tf                  # zitadel_org_member + zitadel_instance_member
│   ├── policies.tf                 # zitadel_login_policy + zitadel_password_complexity_policy
│   ├── message_texts.tf            # verify_email + password_reset + password_change texts
│   └── README.md                   # module technical documentation (inputs/outputs/usage)
├── examples/
│   ├── terraform/
│   │   └── main.tf                 # full example: projects, machine users, project grants, actions, policies
│   ├── terragrunt/
│   │   └── terragrunt.hcl          # example via Terragrunt with root.hcl (includes project_grants)
│   └── terragrunt-local-stand/     # local dev stand
│       ├── docker-compose.yml
│       ├── Makefile
│       ├── terragrunt.hcl
│       ├── config.yaml
│       └── README.md
└── CHANGELOG.md
```

### Module file breakdown

| File | Resources | Rationale |
|---|---|---|
| `versions.tf` | `terraform {}`, `required_providers` | Infrastructure file, standard for all modules |
| `variables_org.tf` | `var.org_id`, `var.org_name`, `var.vault_base_path` | Root org parameters. `org_id` XOR `org_name` — mutually exclusive. |
| `org.tf` | `zitadel_org`, `local.org_id` | Org creation (if `org_name`). `local.org_id` used by all resources. |
| `variables_projects.tf` | `var.projects`, `var.project_grants` | Projects + roles + OIDC apps + cross-org delegation |
| `variables_users.tf` | `var.machine_users` | Machine users with Vault and authorizations |
| `variables_actions.tf` | `var.actions`, `var.flows` | Actions and Flows — an action without a flow is meaningless |
| `variables_members.tf` | `var.org_members`, `var.iam_members` | IAM assignments at both levels |
| `variables_policies.tf` | `var.login_policy`, `var.password_complexity`, `var.message_texts` | Security settings |
| `projects.tf` | `zitadel_project`, `zitadel_project_role` | Roles belong to the project |
| `applications.tf` | `zitadel_application_oidc` | Project OIDC clients |
| `users.tf` | `zitadel_machine_user`, `zitadel_user_grant`, `vault_generic_secret` | Full lifecycle: create → grant → secret |
| `actions.tf` | `zitadel_action`, `zitadel_trigger_actions` | Action + Flow are always created as a pair |
| `members.tf` | `zitadel_org_member`, `zitadel_instance_member`, `data.zitadel_machine_users` | IAM assignments + lookup by name |
| `policies.tf` | `zitadel_login_policy`, `zitadel_password_complexity_policy` | Login settings |
| `message_texts.tf` | 3x message text resources | Uniform templated resources |

---

## Module variables

### Root

| Variable | Type | Required | Description |
|---|---|---|---|
| `org_id` | `string` | ✅ | Zitadel organization numeric ID (Snowflake ID) |
| `vault_base_path` | `string` | no | Base path in Vault for client secrets. Default `""` |

### Projects

| Variable | Type | Description |
|---|---|---|
| `projects` | `map(object)` | Project map. Key = project name. Contains roles and OIDC applications |
| `project_grants` | `list(object)` | List of project delegations to partner orgs. Each element: `project_name`, `granted_org_id`, `role_keys` |

Key fields of `var.projects[name]`:
- `has_project_check` (bool, default: true) — require project grant
- `project_role_assertion` (bool, default: false) — include roles in token
- `roles[]` — list of roles: `key`, `display_name`, `group`
- `applications[]` — list of OIDC applications: `name`, `redirect_uris`, `grant_types`, `app_type`, etc.

### Users

| Variable | Type | Description |
|---|---|---|
| `machine_users` | `map(object)` | Machine user map. Key = username |

Key fields of `var.machine_users[name]`:
- `access_token_type` — `ACCESS_TOKEN_TYPE_BEARER` or `ACCESS_TOKEN_TYPE_JWT`
- `with_secret` (bool) — generate client_id/secret
- `vault.enabled` (bool) — save to Vault
- `vault.path_override` (string) — override path
- `authorizations[]` — `project_name` + `roles[]` (owned project) or `project_grant_key` + `roles[]` (granted project)

**Authorization validation**: the module verifies via `lifecycle.precondition`:
1. That `project_name` exists in `var.projects` (for owned projects)
2. That each role in `roles` exists in the roles of that project (for owned projects)
3. That exactly one of `project_name` or `project_grant_key` is set (validated in the variable)

### Members

| Variable | Type | Description |
|---|---|---|
| `org_members` | `list(object)` | Organization members with org-level roles |
| `iam_members` | `list(object)` | Instance members with system IAM roles |

Fields: `user_id` (numeric ID) or `user_name` (lookup by name via API) + `roles[]`.

### Actions and Flows

| Variable | Type | Description |
|---|---|---|
| `actions` | `map(object)` | JS scripts. Key = action name (= JS function name) |
| `flows` | `list(object)` | flow_type + trigger_type + action_names |

### Policies

| Variable | Type | Description |
|---|---|---|
| `login_policy` | `object \| null` | Login policy: MFA, passwordless, IdP, lifetimes. null = inherit from instance |
| `password_complexity` | `object \| null` | Password strength: length, symbols. null = inherit |
| `message_texts` | `object \| null` | Email notification texts: verify_email, password_reset, password_change |

---

## Module resources

```
zitadel_project                    — for_each var.projects
zitadel_project_role               — for_each flatten(projects.*.roles)
zitadel_project_grant              — for_each { "<project_name>/<granted_org_id>" } from var.project_grants
zitadel_application_oidc           — for_each flatten(projects.*.applications)
zitadel_machine_user               — for_each var.machine_users
zitadel_user_grant                 — for_each flatten(machine_users.*.authorizations)
vault_generic_secret               — for_each { machine_users where vault.enabled=true }
data.zitadel_machine_users         — for_each { members where user_name != "" }
zitadel_org_member                 — for_each var.org_members (resolved by user_id or lookup)
zitadel_instance_member            — for_each var.iam_members (resolved by user_id or lookup)
zitadel_action                     — for_each var.actions
zitadel_trigger_actions            — for_each var.flows (key: "flow_type/trigger_type")
zitadel_login_policy               — count = login_policy != null ? 1 : 0
zitadel_password_complexity_policy — count = password_complexity != null ? 1 : 0
zitadel_verify_email_message_text   — count = message_texts.verify_email != null ? 1 : 0
zitadel_password_reset_message_text — count = message_texts.password_reset != null ? 1 : 0
zitadel_password_change_message_text — count = message_texts.password_change != null ? 1 : 0
```

### Resource creation order

```
zitadel_project
  ├── zitadel_project_role
  ├── zitadel_application_oidc
  ├── zitadel_project_grant        (cross-org delegation)
  └── zitadel_user_grant  ←  depends_on: [zitadel_project_role, zitadel_project_grant]
        ├── via project_id      (owned project)
        ├── via project_grant_id (granted project)
        └── zitadel_machine_user  (via user_id reference)
        └── vault_generic_secret  (via machine_user client_id/secret)
data.zitadel_machine_users  →  zitadel_org_member, zitadel_instance_member
```

### Outputs

| Output | Description | Sensitive |
|---|---|---|
| `project_ids` | `map(name → id)` | no |
| `project_grant_ids` | `map("<project>/<granted_org_id>" → id)` | no |
| `machine_user_ids` | `map(name → id)` | no |
| `machine_user_client_ids` | `map(name → client_id)` | ✅ |
| `application_ids` | `map("project/app" → client_id)` | ✅ |
| `action_ids` | `map(name → id)` | no |
| `vault_secret_paths` | `map(name → vault_path)` | no |

---

## Vault integration

### Storage pattern

```
<vault_base_path>/<user_name>/client-secret
  ├── client-id:     "..."
  └── client-secret: "..."
```

Example for `myenv` environment:
```
myenv/zitadel/internal-users/my-service-account/client-secret
```

### Implementation

```hcl
resource "vault_generic_secret" "machine_user_secret" {
  for_each = local.vault_users

  path = each.value.vault.path_override != "" ? each.value.vault.path_override : (
    "${var.vault_base_path}/${each.key}/client-secret"
  )

  data_json = jsonencode({
    client-id     = zitadel_machine_user.this[each.key].client_id
    client-secret = zitadel_machine_user.this[each.key].client_secret
  })
}
```

### KV engine requirements

Vault must have a KV v2 engine configured at the base path.

**Production** (via terraform):
```hcl
resource "vault_mount" "zitadel" {
  path    = "myenv"
  type    = "kv"
  options = { version = "2" }
}
```

**Local stand** — the KV engine `local/` is created automatically by the `vault-init` service in docker compose.

### Vault provider configuration

**Production** (via root.hcl):
```hcl
provider "vault" {
  address   = var.vault_addr
  auth_login_jwt {
    role = "gitlab-ci"
    jwt  = var.ci_job_jwt
  }
}
```

**Local stand**:
```hcl
provider "vault" {
  address = "http://localhost:8200"
  token   = "local-dev-root-token"
}
```
