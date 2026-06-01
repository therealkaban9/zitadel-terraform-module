# Zitadel Terraform Provider Entities

Full table of Zitadel entities and their support in the module.

**Status:**
- ✅ Implemented in the module
- ⚠️ Available in the provider but not implemented in the module
- ❌ Not in the provider (implemented via API or Zitadel UI)

---

| # | Entity (from spec / config.yaml) | Terraform resource | Status | Description | Notes |
|---|---|---|---|---|---|
| 1 | **Organization** | `zitadel_org` | ✅ | The organization in Zitadel — root container for all entities. Contains users, projects, and policies. | `var.org_name` — creates a new organization. `var.org_id` — uses an existing one. Mutually exclusive: exactly one must be set. The created `org_id` is available via `output.org_id`. |
| 2 | **Org Member** (managers) | `zitadel_org_member` | ✅ | Assigns an org-level role to a user. Example roles: `ORG_OWNER`, `ORG_USER_MANAGER`, `ORG_SETTINGS_MANAGER`. Used for granting administrative access to the org. | Supports `user_name` (lookup by name via `data.zitadel_machine_users`) and `user_id` (direct ID). |
| 3 | **IAM / Instance Member** (managers) | `zitadel_instance_member` | ✅ | Assigns system IAM roles at the Zitadel instance level. Example roles: `IAM_OWNER`, `IAM_LOGIN_CLIENT`. Used for Custom Login UI and infrastructure SAs. | Controls permissions across the entire instance, not just one org. `IAM_LOGIN_CLIENT` — minimum required role for Custom Login UI. |
| 4 | **Project** | `zitadel_project` | ✅ | A project is a container for roles, applications, and authorizations. Belongs to an organization. Key settings: `has_project_check`, `project_role_assertion`, `project_role_check`. | The map key in `var.projects` is used as the project name. The project is created in the `org_id` organization. |
| 5 | **Project Role** | `zitadel_project_role` | ✅ | A role within a project. Assigned to users via `zitadel_user_grant`. Fields: `key` (unique identifier), `display_name`, `group` (UI grouping). | The role key is used in `authorizations[].roles`. Recommended format: `"domain/action"`. |
| 6 | **Machine User** (internal users) | `zitadel_machine_user` | ✅ | Service account for machine-to-machine authentication (client credentials flow). Generates `client_id` + `client_secret` when `with_secret = true`. | After recreating a user, the secret must be re-saved to Vault (Terraform does this automatically via `vault_generic_secret`). |
| 7 | **Machine Key** (JWT key pair) | `zitadel_machine_key` | ⚠️ | A key pair for JWT-based machine user authentication (alternative to client_secret). A more secure M2M authentication method without transmitting a secret. | Not implemented in the module. Used when `access_token_type = JWT` and key-pair authentication is preferred over client_secret. |
| 8 | **Personal Access Token** | `zitadel_personal_access_token` | ✅ | A long-lived static token for a specific machine user. Used in services that do not support the OAuth client credentials flow (e.g. Custom Login UI). `token` (sensitive) is returned only on creation — saved to Vault. | `expiration_date` — RFC3339 string or `null`/`""` for a non-expiring token. Token stored at `vault_base_path/<name>/pat`. |
| 9 | **User Grant / Authorization** | `zitadel_user_grant` | ✅ | Authorizes a user for roles in a specific project. One grant = user + project + list of roles. | The module validates via `lifecycle.precondition` that `project_name` and `roles` exist in `var.projects`. |
| 10 | **Action** (JS script) | `zitadel_action` | ✅ | A JavaScript script executed at runtime in Zitadel on specific events. Used for token enrichment, custom authentication logic. | The action name in Terraform MUST match the JS function name in `script`. The `timeout` field uses Go duration format: `"10s"`, `"1m"`. |
| 11 | **Flow / Trigger** | `zitadel_trigger_actions` | ✅ | Binds an action to an authentication event (flow_type + trigger_type). One flow+trigger pair = one resource. Supports multiple actions per trigger. | Supported flow_type values: `EXTERNAL_AUTHENTICATION`, `INTERNAL_AUTHENTICATION`, `CUSTOMISE_TOKEN`, `SAML_RESPONSE`. |
| 12 | **Login Policy** | `zitadel_login_policy` | ✅ | Organization login policy: MFA, passwordless, external IdPs, session behavior. Overrides instance defaults. | Includes `login_behavior_and_security` fields: `password_check_lifetime`, `mfa_init_skip_lifetime`, `second/multi_factor_check_lifetime`. Empty string = inherit from instance. |
| 13 | **Password Complexity Policy** | `zitadel_password_complexity_policy` | ✅ | Password strength requirements: length, case, digits, special characters. Overrides instance settings. | `min_length` is limited to 72 characters (bcrypt limitation). |
| 14 | **Message Text: Verify Email** | `zitadel_verify_email_message_text` | ✅ | Custom email text for confirming an email address on registration or address change. Fields: `subject`, `title`, `text`, `button_text`, `greeting`, `footer_text`, `pre_header`. | All message text resources support multiple languages (field `language`, ISO 639-1). |
| 15 | **Message Text: Password Reset** | `zitadel_password_reset_message_text` | ✅ | Custom email text for password reset (the "Forgot password?" link). | — |
| 16 | **Message Text: Password Change** | `zitadel_password_change_message_text` | ✅ | Custom email text notifying the user of a successful password change. | — |
| 16a | **Message Text: Init** | `zitadel_init_message_text` | ✅ | Account initialization email (first-time activation of a new user). | — |
| 16b | **Message Text: Verify Email OTP** | `zitadel_verify_email_otp_message_text` | ✅ | Email with an OTP code for email verification (SECOND_FACTOR_TYPE_OTP_EMAIL). | — |
| 16c | **Message Text: Verify Phone** | `zitadel_verify_phone_message_text` | ✅ | Notification for phone number verification. | — |
| 16d | **Message Text: Verify SMS OTP** | `zitadel_verify_sms_otp_message_text` | ✅ | SMS message with OTP code for second factor (SECOND_FACTOR_TYPE_OTP_SMS). | — |
| 16e | **Message Text: Passwordless Registration** | `zitadel_passwordless_registration_message_text` | ✅ | Email for passkey/FIDO2 registration (PASSWORDLESS_TYPE_ALLOWED). | — |
| 16f | **Message Text: Domain Claimed** | `zitadel_domain_claimed_message_text` | ✅ | Notification about a user being linked to an organization via domain claim. | — |
| 17 | **Message Text: Invite User** | `zitadel_default_invite_user_message_text` | ⚠️ | Invitation email for new users. | **Limitation**: available at instance level only. No org-level resource in the provider. |
| 18 | **Message Text: Notification** | `zitadel_notification_policy` | ⚠️ | Manages system notifications. | **Limitation**: the provider supports only toggling notification channels on/off. Custom notification texts at org level are not supported. |
| 19 | **Vault Secret** | `vault_generic_secret` | ✅ | Saves machine user `client_id`/`client_secret` and Personal Access Token to HashiCorp Vault after generation. | KV v2 engine. Paths: `vault_base_path/<name>/client-secret` and `vault_base_path/<name>/pat`. |
| 20 | **Application OIDC** | `zitadel_application_oidc` | ✅ | OIDC application within a project. Generates `client_id` (and `client_secret` if `auth_method_type != NONE`). Supports web, SPA, native types. Supports Login UI version selection via `login_version`. | `login_version.login_v2 {}` — forces Login V2 (Next.js); `login_v1 = true` — Login V1. `client_secret` is not saved to Vault automatically. |
| 20a | **SMTP Email Provider** | `zitadel_email_provider_smtp` | ✅ | Configures the SMTP server for sending email notifications (email verification, password reset, etc.). Instance-level — applies to all orgs. | `password` is passed via `type = "var"` or `type = "vault"`. Password is not saved to state when using Vault. |
| 21 | **Application SAML** | `zitadel_application_saml` | ⚠️ | SAML SP application within a project. Used for integrating with legacy systems that support only SAML. | Not implemented in the module. Added on request. |
| 22 | **Application API** | `zitadel_application_api` | ⚠️ | API application (not OIDC, not SAML) — for M2M scenarios with token verification via introspection. | Not implemented in the module. |
| 23 | **Application Key** | `zitadel_application_key` | ⚠️ | A key pair for JWT-based OIDC application authentication (analogous to machine_key for apps). | Not implemented. Used with `auth_method_type = OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT`. |
| 24 | **IdP OIDC** (org) | `zitadel_org_idp_oidc` | ✅ | External OIDC Identity Provider at the organization level (Google, GitHub, external corporate IdP, etc.). Supports explicit endpoints — needed when token/userinfo are on a different domain (e.g. via an internal gateway). | `idps[].client_secret` ends up in the terraform state — pass it via `data.vault_generic_secret`, never hardcode. After creating the IdP, its ID is available via `output.idp_ids` for adding to `login_policy.idps`. |
| 25 | **IdP SAML** (org) | `zitadel_org_idp_saml` | ⚠️ | External SAML Identity Provider at the organization level. | Not implemented. |
| 26 | **IdP JWT** (org) | `zitadel_org_idp_jwt` | ⚠️ | External JWT provider at the organization level. | Not implemented. |
| 27 | **IdP LDAP** (org) | `zitadel_org_idp_ldap` | ⚠️ | LDAP Identity Provider (Active Directory) at the organization level. | Not implemented. |
| 28 | **Domain** | `zitadel_domain` | ⚠️ | Custom domain for an organization. Used for custom `login_hint` and `issuer`. | Not implemented in the module. Added when a custom domain is needed. |
| 29 | **Org Metadata** | `zitadel_org_metadata` | ⚠️ | Arbitrary key-value metadata for the organization. Accessible via the Zitadel API. | Not implemented. |
| 30 | **User Metadata** | `zitadel_user_metadata` | ⚠️ | Arbitrary key-value metadata for a user. Accessible in tokens via Actions. | Not implemented. |
| 31 | **Human User** | `zitadel_human_user` | ⚠️ | A regular user (non-service). Used for creating accounts with login/password. | Not implemented. The current module manages only machine users. |
| 32 | **Project Grant** | `zitadel_project_grant` | ✅ | Grants access to a project to another organization (cross-org federation). Allows the org owner to delegate their project to a partner org: partner users receive `user_grant` via `project_grant_id`. | `var.project_grants[]` — list of grants. Resource key: `"<project_name>/<granted_org_id>"`. Empty `role_keys = []` delegates all project roles. |
| 32a | **Project Grant Member** | `zitadel_project_grant_member` | ⚠️ | Assigns a user a management role for a specific project grant. | Not implemented. Added when grant management rights are needed in the partner org. |
| 32b | **User Grant (via project_grant_id)** | `zitadel_user_grant` | ✅ | Authorizes a user for roles in a granted (delegated) project. Uses `project_grant_id` instead of `project_id`. | Set via `machine_users[].authorizations[].project_grant_key = "<project_name>/<granted_org_id>"`. |
| 33 | **Lockout Policy** | `zitadel_lockout_policy` | ⚠️ | Account lockout policy after N failed login attempts. | Not implemented. |
| 34 | **Label Policy** | `zitadel_label_policy` | ⚠️ | Custom UI branding: logo, colors, fonts for the organization's login page. | Not implemented. |
| 35 | **Languages** | ❌ | ❌ | List of allowed UI languages (`allowed_languages`). | **Limitation**: managed at instance level only (`zitadel_default_login_policy`), not at org level. No org-level resource in the provider. |

---

## Limitations and notes

1. **`invite_user` message text** — the provider only has `zitadel_default_invite_user_message_text` (instance-level). No org-level resource. Implement as instance-level or skip.

2. **`notification` message text** — the `zitadel_notification_policy` provider manages only enabling/disabling SMS/Email channels. Custom notification texts at org level are not supported.

3. **Language settings** — `default_settings.language.allowed/default` has no direct org-level resource in the provider. Managed via instance-level `zitadel_default_login_policy`.

4. **Action state** — `zitadel_action` has no `state` field (active/inactive). To deactivate — delete the resource.

5. **Machine user state** — `deactivated`/`deleted` is managed via Terraform `lifecycle` + a conditional resource. There is no `state` field in the provider.

6. **`scriptFromFile`** — not a native provider capability. Implemented via the `file()` Terraform function in the `script` variable.

7. **Vault provider** — requires a configured Vault. In production it uses Vault auth via AppRole or JWT (GitLab CI). In dev mode — a static root token.

8. **`user_name` lookup in members** — `data.zitadel_machine_users` returns only machine users. Human users must be set via `user_id`. Lookup only works for users that exist at the time of `terraform plan`. If a machine user is being created in the same run — two apply passes are needed.

9. **OIDC Application client_secret** — `zitadel_application_oidc` does not save client_secret automatically. If needed — save via a separate `vault_generic_secret` resource or rotate manually via the Zitadel UI.

10. **IdP client credentials in state** — `idps[].client_secret` is stored in plaintext in the terraform state. Use `data.vault_generic_secret` to read credentials in terragrunt.hcl and pass them as input. Never hardcode in config.yaml.

11. **IdP: OIDC + OAuth** — the module supports `zitadel_org_idp_oidc` (discovery via issuer) and `zitadel_org_idp_oauth` (explicit endpoints). The provider also provides `zitadel_org_idp_saml`, `zitadel_org_idp_jwt`, `zitadel_org_idp_ldap` — may be added as needed.

12. **SMTP — instance level** — `zitadel_email_provider_smtp` configures SMTP for the entire instance, not for a specific org. Org-level SMTP is absent in the provider.

13. **PAT `token` on creation only** — `zitadel_personal_access_token.token` is available only on first creation. After terraform apply the token is saved to Vault (if `pat.vault.enabled = true`). On recreation (e.g. changing expiration_date) a new token is generated.

14. **Project Grant vs Project** — `zitadel_project_grant` is created in the context of the owner org (`org_id`). Users in the granted org receive `user_grant` via `project_grant_id`. One project can be simultaneously granted to multiple orgs — the resource key `"<project_name>/<granted_org_id>"` is unique per pair.

15. **`project_grant_key` in authorizations** — when authorizing on a granted project use `project_grant_key = "<project_name>/<granted_org_id>"` instead of `project_name`. The values are mutually exclusive: set only one of the two fields.
