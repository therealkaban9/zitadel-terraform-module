# Terraform Module: Zitadel

Manages Zitadel Identity Provider entities via [terraform-provider-zitadel](https://registry.terraform.io/providers/zitadel/zitadel/latest).
Covers the full lifecycle: projects, roles, service accounts, actions/flows, security policies, notification texts.
Supports HashiCorp Vault integration for storing client secrets.

---

## Module files

> **Note:** Terraform does not support subdirectories inside a module — all `.tf` files
> must be in the root directory. Variables are split into separate `variables_*.tf` files
> with logical prefixes; resources are split into themed `.tf` files.

| File | Resources / Variables | Purpose |
|---|---|---|
| `versions.tf` | `terraform {}` | Terraform and provider version requirements (zitadel ≥ 2.0, vault ≥ 3.0) |
| `variables_org.tf` | `var.org_id`, `var.vault_base_path` | Root parameters: organization ID and base Vault path |
| `variables_projects.tf` | `var.projects` | Project, role, and OIDC application parameters |
| `variables_users.tf` | `var.machine_users` | Machine user, Vault, and authorization parameters |
| `variables_actions.tf` | `var.actions`, `var.flows` | JS action and flow trigger parameters |
| `variables_members.tf` | `var.org_members`, `var.iam_members` | Org and instance IAM member parameters (lookup by user_name or user_id) |
| `variables_idps.tf` | `var.idps` | OIDC Identity Provider parameters (external IdP, Google, etc.) |
| `variables_policies.tf` | `var.login_policy`, `var.password_complexity`, `var.message_texts` | Security policies, session lifetimes, notification texts |
| `outputs.tf` | — | Output values: IDs of projects, users, applications, IdPs, Vault paths |
| `projects.tf` | `zitadel_project`, `zitadel_project_role` | Projects and their roles; roles are used in user_grant |
| `applications.tf` | `zitadel_application_oidc` | Project OIDC applications (client_id/secret for web/native/SPA) |
| `idps.tf` | `zitadel_org_idp_oidc` | External OIDC Identity Providers for the organization |
| `users.tf` | `zitadel_machine_user`, `zitadel_user_grant`, `vault_generic_secret` | Service accounts, role assignment to projects, saving secrets to Vault |
| `actions.tf` | `zitadel_action`, `zitadel_trigger_actions` | Event-processing JS scripts and their binding to flow/trigger |
| `members.tf` | `zitadel_org_member`, `zitadel_instance_member`, `data.zitadel_machine_users` | IAM assignments; user lookup by name |
| `policies.tf` | `zitadel_login_policy`, `zitadel_password_complexity_policy` | Login policies, login behavior/security, password complexity |
| `message_texts.tf` | `zitadel_verify_email_message_text`, `zitadel_password_reset_message_text`, `zitadel_password_change_message_text` | Custom email notification texts |

---

## Resources

Full table of Zitadel entities and their support in the module.

| Resource | Terraform resource | Description | Example configuration (YAML) |
|---|---|---|---|
| **Project** | `zitadel_project` | Container for roles and applications. Belongs to the organization. Used for grouping service access rights. | `projects:`<br>`  "MyProject":`<br>`    has_project_check: true` |
| **Project Role** | `zitadel_project_role` | Role within a project. Assigned to users via user_grant. Supports grouping via `group`. | `roles:`<br>`  - key: pim/manage`<br>`    display_name: PIM Manager`<br>`    group: platform` |
| **Machine User** | `zitadel_machine_user` | Service account for machine-to-machine authentication. Generates `client_id` + `client_secret`. | `machine_users:`<br>`  my-service:`<br>`    access_token_type: ACCESS_TOKEN_TYPE_BEARER`<br>`    with_secret: true` |
| **User Grant** | `zitadel_user_grant` | Authorization: binding a user to roles in a specific project. | `authorizations:`<br>`  - project_name: MyProject`<br>`    roles: [pim/manage]` |
| **OIDC Application** | `zitadel_application_oidc` | Project OIDC client for web/native/SPA applications. Generates `client_id`. Configured inside `projects.<name>.applications[]`. | `applications:`<br>`  - name: my-app`<br>`    redirect_uris: [https://app/callback]`<br>`    grant_types: [OIDC_GRANT_TYPE_AUTHORIZATION_CODE]`<br>`    app_type: OIDC_APP_TYPE_WEB` |
| **IdP OIDC** | `zitadel_org_idp_oidc` | External OIDC Identity Provider for the organization. Supports explicit endpoints (needed when token/userinfo are on a different domain). | `idps:`<br>`  - name: External IdP`<br>`    issuer: https://idp.example.com`<br>`    client_id: <id>`<br>`    scopes: [openid, profile, email, phone]` |
| **Vault Secret** | `vault_generic_secret` | Saves machine user `client_id`/`client_secret` to HashiCorp Vault after generation. | `vault:`<br>`  enabled: true`<br>`  path_override: ""` |
| **Action** | `zitadel_action` | JavaScript script executed at runtime in Zitadel. The JS function name must match the action name. | `actions:`<br>`  enrichUser:`<br>`    script: \|`<br>`      function enrichUser(ctx, api) {}`<br>`    timeout: "10s"` |
| **Trigger Actions** | `zitadel_trigger_actions` | Binds actions to a flow event (flow_type + trigger_type). One resource = one flow+trigger pair. | `flows:`<br>`  - flow_type: FLOW_TYPE_EXTERNAL_AUTHENTICATION`<br>`    trigger_type: TRIGGER_TYPE_POST_AUTHENTICATION`<br>`    action_names: [enrichUser]` |
| **Org Member** | `zitadel_org_member` | User membership in the organization with org-level roles (ORG_OWNER, ORG_USER_MANAGER, etc.). | `org_members:`<br>`  - user_id: "123456"`<br>`    roles: [ORG_OWNER]` |
| **Instance Member** | `zitadel_instance_member` | User membership in the Zitadel instance with system IAM roles (IAM_OWNER, IAM_LOGIN_CLIENT, etc.). | `iam_members:`<br>`  - user_id: "123456"`<br>`    roles: [IAM_LOGIN_CLIENT]` |
| **Login Policy** | `zitadel_login_policy` | Organization login policy: MFA, passwordless, external IdPs, registration. Overrides instance defaults. | `login_policy:`<br>`  force_mfa: false`<br>`  passwordless_type: PASSWORDLESS_TYPE_ALLOWED`<br>`  second_factors: [SECOND_FACTOR_TYPE_OTP]` |
| **Password Complexity** | `zitadel_password_complexity_policy` | Password strength requirements: length, case, digits, special characters. Overrides instance defaults. | `password_complexity:`<br>`  min_length: 12`<br>`  has_uppercase: true`<br>`  has_symbol: true` |
| **Verify Email Text** | `zitadel_verify_email_message_text` | Custom email text for confirming a user's email address. | `message_texts:`<br>`  verify_email:`<br>`    language: en`<br>`    subject: Verify your email`<br>`    button_text: Verify` |
| **Password Reset Text** | `zitadel_password_reset_message_text` | Custom email text for password reset (the "Forgot password?" link). | `message_texts:`<br>`  password_reset:`<br>`    language: en`<br>`    subject: Reset your password`<br>`    button_text: Reset Password` |
| **Password Change Text** | `zitadel_password_change_message_text` | Custom email text notifying the user of a successful password change. | `message_texts:`<br>`  password_change:`<br>`    language: en`<br>`    subject: Password changed`<br>`    button_text: Confirm` |
| **Invite User Text** | — | Invitation email. Available at instance level only (`zitadel_default_invite_user_message_text`). Org level is not supported by the provider. | — |
| **Notification Text** | — | Custom system notification texts. At org level the provider only supports a toggle (on/off), not custom texts. | — |

---

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.5.7 |
| zitadel/zitadel | >= 2.0 |
| hashicorp/vault | >= 3.0 |

---

## Vault integration

Machine user client secrets are saved to Vault automatically when `vault.enabled = true`.

**Path pattern:**
```
<vault_base_path>/<user_name>/client-secret
```

**Secret structure:**
```json
{
  "client-id":     "...",
  "client-secret": "..."
}
```

**Example path for `myenv` environment:**
```
myenv/zitadel/internal-users/my-service-account/client-secret
```

The path for a specific user can be overridden via `vault.path_override`.

---

## Usage

```hcl
module "zitadel" {
  source = "git::https://gitlab.example.com/my-infra/modules/zitadel.git//module?ref=0.1.0"

  org_id          = "123456789012345678"
  vault_base_path = "myenv/zitadel/internal-users"

  projects = {
    "My Project" = {
      roles = [
        { key = "service/read", display_name = "Service Read" }
      ]
    }
  }

  machine_users = {
    "my-service-account" = {
      description = "My service"
      with_secret = true
      vault       = { enabled = true }
      authorizations = [
        { project_name = "My Project", roles = ["service/read"] }
      ]
    }
  }
}
```

---

## Inputs

<!-- BEGIN_TF_DOCS -->

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| org_id | Zitadel organization ID | `string` | — | yes |
| vault_base_path | Base path in Vault for client secrets | `string` | `""` | no |
| projects | Project map with roles and OIDC applications | `map(object)` | `{}` | no |
| machine_users | Machine user map with vault and authorizations | `map(object)` | `{}` | no |
| idps | List of OIDC Identity Providers (issuer, endpoints, client credentials, scopes) | `list(object)` | `[]` | no |
| actions | JS action map with timeout and allowed_to_fail | `map(object)` | `{}` | no |
| flows | List of flow triggers (flow_type + trigger_type + action_names) | `list(object)` | `[]` | no |
| org_members | List of org members with ORG_* roles; supports `user_name` and `user_id` | `list(object)` | `[]` | no |
| iam_members | List of instance IAM members with IAM_* roles; supports `user_name` and `user_id` | `list(object)` | `[]` | no |
| login_policy | Login policy (MFA, passwordless, IdP, login behavior/security lifetimes) | `object` | `null` | no |
| password_complexity | Password complexity policy | `object` | `null` | no |
| message_texts | Email notification texts (verify_email, password_reset, password_change) | `object` | `null` | no |

<!-- END_TF_DOCS -->

---

## Outputs

| Name | Description | Sensitive |
|------|-------------|-----------|
| project_ids | Map of project names → IDs | no |
| machine_user_ids | Map of user names → IDs | no |
| machine_user_client_ids | Map of user names → client_id | **yes** |
| application_ids | Map of `<project>/<app>` → OIDC application client_id | **yes** |
| idp_ids | Map of IdP names → numeric ID (used in `login_policy.idps`) | no |
| action_ids | Map of action names → ID | no |
| vault_secret_paths | Map of user names → Vault path | no |

---

## Known limitations

| Limitation | Description |
|---|---|
| `invite_user` message text | Available at instance level only (`zitadel_default_invite_user_message_text`), not org |
| `notification` message text | Provider does not support custom notification texts at org level |
| Language settings | The list of allowed languages (`allowed_languages`) is managed at instance level only |
| Machine user state | Deactivating/deleting a user is done by removing the resource, not via a `state` field |
| Action JS validation | Action name matching the JS function name is validated only by the Zitadel server, not the provider |
| `user_name` lookup in members | `data.zitadel_machine_users` returns only machine users. Human users must be set via `user_id`. If the user does not exist at plan time, the lookup will fail. |
| OIDC Application client_secret | `zitadel_application_oidc` does not save client_secret to Vault automatically. If needed — rotate the secret manually and save via a separate `vault_generic_secret` resource. |
| IdP client credentials | `idps[].client_secret` is stored in the terraform state. In production pass it via `data.vault_generic_secret`, never hardcode in config.yaml. |
| IdP OIDC only | The module supports only `zitadel_org_idp_oidc`. SAML, JWT, LDAP IdPs are in the provider but not implemented. |
