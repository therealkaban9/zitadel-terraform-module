# config.yaml Specification

Complete description of all keywords in the configuration file `config.yaml`.
Used as the input file for terragrunt via `yamldecode(file("config.yaml"))`.

---

## Root parameters

```yaml
# org_name: organization name to create via Terraform. Mutually exclusive with org_id.
# If set — the module creates the organization itself (zitadel_org resource).
org_name: "Example Organization"

# org_id: ID of an existing Zitadel organization. Mutually exclusive with org_name.
# Format: numeric string (Snowflake ID). Obtained from output.org_id after the first apply.
# org_id: "123456789012345678"

# Base path in Vault for storing machine user client secrets.
# Full secret path: vault_base_path/<user_name>/client-secret
# First segment — the KV engine name in Vault (must exist before apply).
vault_base_path: "myenv/zitadel/internal-users"
```

---

## `projects`

```yaml
projects:
  # Map key — the project name in Zitadel (shown in UI). May contain spaces.
  "PlatformA Partners":

    # has_project_check: require a project grant when authorizing.
    # true  — the user must have an explicit user_grant on this project (recommended for prod).
    # false — project authorization is not checked.
    has_project_check: true

    # project_role_assertion: enables assertion of user roles in the access token.
    # true  — roles are added to the access token claim (available without a userinfo request).
    # false — roles are not added to the token (a separate /oidc/v1/userinfo call is needed).
    project_role_assertion: true

    # project_role_check: require at least one role when authorizing on the project.
    # true  — the user must have at least one role in the project.
    # false — authorization does not check for a specific role.
    project_role_check: false

    roles:
      - # key: unique role identifier within the project.
        # Used in authorizations[].roles. Recommended format: "domain/action".
        key: api/service-a/manage

        # display_name: human-readable role name for display in the UI.
        display_name: "Service A API Management"

        # group: role grouping in the Zitadel UI (optional).
        # All roles with the same group are displayed together.
        group: api

    applications:
      - # name: application name in the Zitadel UI.
        name: partner-portal

        # redirect_uris: list of URIs Zitadel redirects to after successful authentication.
        # In prod these should use https. In dev, http is allowed when dev_mode: true.
        redirect_uris:
          - "https://portal.example.com/auth/callback"

        # post_logout_redirect_uris: URI to redirect to after logout.
        # Used when calling the end_session endpoint.
        post_logout_redirect_uris:
          - "https://portal.example.com/"

        # additional_origins: additional CORS origins (beyond redirect_uris).
        # Needed if API calls come from a domain that doesn't match the redirect_uri.
        additional_origins:
          - "https://api.portal.example.com"

        # response_types: what to return in the redirect from the authorization endpoint.
        # Allowed values:
        #   OIDC_RESPONSE_TYPE_CODE
        #     — Authorization Code: returns a code that is then exchanged for tokens.
        #       Recommended for all confidential clients (web apps with a backend).
        #   OIDC_RESPONSE_TYPE_ID_TOKEN
        #     — Implicit Flow (id_token): returns id_token directly in the redirect.
        #       For SPAs without a backend. Less secure — token is visible in the URL.
        #   OIDC_RESPONSE_TYPE_TOKEN
        #     — Implicit Flow (access_token): returns access_token in the redirect.
        #       Legacy, not recommended. Vulnerable to token leakage.
        response_types:
          - OIDC_RESPONSE_TYPE_CODE

        # grant_types: which OAuth2 flows are allowed for this application.
        # Allowed values:
        #   OIDC_GRANT_TYPE_AUTHORIZATION_CODE
        #     — Primary recommended flow. code → token exchange via backend.
        #       Used with PKCE for public clients.
        #   OIDC_GRANT_TYPE_IMPLICIT
        #     — Deprecated implicit flow. Not recommended (RFC 9700).
        #       Replaced by Authorization Code + PKCE.
        #   OIDC_GRANT_TYPE_REFRESH_TOKEN
        #     — Allows obtaining a refresh_token for offline access.
        #       Add together with AUTHORIZATION_CODE for long-lived sessions.
        #   OIDC_GRANT_TYPE_DEVICE_CODE
        #     — Device Authorization Grant (RFC 8628). For devices without a browser:
        #       Smart TV, CLI tools, IoT. The user confirms on another device.
        #   OIDC_GRANT_TYPE_TOKEN_EXCHANGE
        #     — Token Exchange (RFC 8693). Exchange tokens between services without
        #       re-authenticating the user (service impersonation, delegation).
        grant_types:
          - OIDC_GRANT_TYPE_AUTHORIZATION_CODE
          - OIDC_GRANT_TYPE_REFRESH_TOKEN

        # app_type: type of client application. Affects available authentication methods.
        # Allowed values:
        #   OIDC_APP_TYPE_WEB
        #     — Web application with a server-side backend. Confidential client.
        #       Can safely store client_secret. Use with auth_method_type BASIC/POST.
        #   OIDC_APP_TYPE_USER_AGENT
        #     — SPA / browser application. Public client (no server side).
        #       Cannot store a secret → auth_method_type must be NONE.
        #   OIDC_APP_TYPE_NATIVE
        #     — Mobile or desktop application. Public client.
        #       Uses PKCE. auth_method_type must be NONE.
        app_type: OIDC_APP_TYPE_WEB

        # auth_method_type: how the client authenticates during token exchange.
        # Allowed values:
        #   OIDC_AUTH_METHOD_TYPE_BASIC
        #     — HTTP Basic Authentication: client_id:client_secret in the Authorization header.
        #       Standard method for confidential web apps.
        #   OIDC_AUTH_METHOD_TYPE_POST
        #     — client_id and client_secret passed in the POST body.
        #       Alternative to BASIC for systems that don't support headers.
        #   OIDC_AUTH_METHOD_TYPE_NONE
        #     — No client authentication (public client).
        #       Required for SPA (USER_AGENT) and Native applications.
        #       Requires PKCE for Authorization Code Flow security.
        #   OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT
        #     — Client signs a JWT with its private key (RFC 7523).
        #       Most secure method: secret is never transmitted over the network.
        #       Requires a `zitadel_application_key` resource.
        auth_method_type: OIDC_AUTH_METHOD_TYPE_BASIC

        # dev_mode: true — disables https validation in redirect_uris.
        # FOR LOCAL DEVELOPMENT ONLY. Always false in prod.
        dev_mode: false

        # access_token_type: format of the issued access token.
        # Allowed values:
        #   OIDC_TOKEN_TYPE_BEARER
        #     — Opaque token. The Resource Server calls Zitadel's introspection endpoint to verify.
        #       Recommended by default.
        #   OIDC_TOKEN_TYPE_JWT
        #     — Self-signed JWT. The Resource Server verifies the signature locally
        #       using Zitadel's public key (JWKS endpoint). No network calls needed.
        #       Use when the Resource Server cannot reach Zitadel (offline/airgap).
        access_token_type: OIDC_TOKEN_TYPE_BEARER

        # login_version: force a specific Login UI version for this application.
        # If not set (null) — inherits from the instance.
        # Mutually exclusive: login_v1 and login_v2 cannot be set simultaneously.
        login_version:

          # login_v1: true — force Login V1 (classic UI).
          # login_v1: true

          # login_v2: {} — force Login V2 (Next.js).
          login_v2:
            # base_uri: custom Login V2 URL.
            # Empty string "" — use the instance's default URI.
            base_uri: ""
```

---

---

## `project_grants`

Delegation of owned projects to partner organizations (cross-org federation).

```yaml
# project_grants: list of project grants to other orgs.
# Creates a zitadel_project_grant for each element.
# After creation the partner org can assign its users roles in this project.
project_grants:

  - # project_name: project name from the projects section (MUST exist).
    # Terraform will verify this via lifecycle.precondition.
    project_name: "PlatformA Partners"

    # granted_org_id: numeric Snowflake ID of the partner organization.
    # Obtained from Zitadel UI: Organizations → select org → copy ID.
    granted_org_id: "222222222222222222"

    # role_keys: list of role keys available for assignment in the partner org.
    # [] — delegate all project roles (not recommended for prod).
    # It is recommended to explicitly restrict the role list for each partner org.
    role_keys:
      - api/service-a/manage
      - api/service-b/manage
      - pim/manage

  - project_name: "PlatformA Partners"
    granted_org_id: "333333333333333333"
    role_keys:
      - pim/manage
```

After creating `project_grants`, machine users can be authorized on the granted project via `project_grant_key`:

```yaml
machine_users:
  internal-partner-a-svc:
    description: "Service account accessing project via grant"
    vault:
      enabled: true
    authorizations:
      - # project_grant_key: "<project_name>/<granted_org_id>"
        # Mutually exclusive with project_name — use only one of the two.
        project_grant_key: "PlatformA Partners/222222222222222222"
        roles:
          - pim/manage
          - api/service-a/manage
```

---

## `machine_users`

```yaml
machine_users:
  # Map key — username in Zitadel. Format: lowercase letters, digits, hyphens.
  # Used as the username during authentication.
  internal-service-account:

    # description: description of the service account's purpose (optional, max 500 characters).
    description: "Internal service account"

    # access_token_type: format of the access token when authenticating via client credentials.
    # Allowed values:
    #   ACCESS_TOKEN_TYPE_BEARER
    #     — Opaque token. The Resource Server verifies via the introspection endpoint.
    #       Recommended by default for most services.
    #   ACCESS_TOKEN_TYPE_JWT
    #     — Self-signed JWT. Verified locally via JWKS. No network calls during validation.
    #       Use when the service cannot call Zitadel for token verification.
    access_token_type: ACCESS_TOKEN_TYPE_BEARER

    # with_secret: generate client_id + client_secret (for client credentials flow).
    # true  — generates a client_id/client_secret pair. The secret is available only right after generation.
    # false — client_id only (for JWT key pair authentication via zitadel_machine_key).
    with_secret: true

    vault:
      # enabled: save client_id/client_secret to Vault after generation.
      # true  — Terraform saves the data to Vault at vault_base_path/<name>/client-secret.
      # false — data is not saved to Vault (only in terraform state — insecure!).
      enabled: true

      # path_override: explicit path in Vault (overrides vault_base_path/<name>/client-secret).
      # Empty string "" — use the automatic path.
      # Example: "k8s-prod/zitadel/prod/custom-name/client-secret"
      path_override: ""

    # pat: Personal Access Token for API access without the OAuth flow.
    # Useful for services that need direct access to the Zitadel Management API
    # (e.g. Custom Login UI, CI/CD integrations).
    # The token is generated by Zitadel on creation and returned only once.
    pat:

      # expiration_date: token expiration.
      # null or ""               — non-expiring token (recommended for services)
      # "2030-01-01T00:00:00Z"  — token expires at the given date (RFC3339)
      # IMPORTANT: changing expiration_date recreates the token (ForceNew).
      expiration_date: null

      vault:
        # enabled: save the token to Vault after generation.
        # Recommended true — without Vault the token will only be in the terraform state.
        enabled: true

        # path_override: explicit path in Vault (overrides vault_base_path/<name>/pat).
        # Empty string "" — use the automatic path.
        path_override: ""

    # authorizations: user authorizations for roles in projects.
    # One element = one user_grant (user + project + roles).
    # Fields project_name and project_grant_key are mutually exclusive: set only one.
    authorizations:
      # Option 1: owned project (project belongs to the current org)
      - # project_name: project name from var.projects (MUST exist).
        # Terraform will verify the project and roles via lifecycle.precondition.
        project_name: "PlatformA Partners"

        # roles: list of role keys (MUST exist in the specified project).
        roles:
          - api/service-a/manage
          - api/service-b/manage

      # Option 2: granted project (project delegated from another org)
      # - # project_grant_key: "<project_name>/<granted_org_id>"
      #   # Must match a key in var.project_grants.
      #   project_grant_key: "PlatformA Partners/222222222222222222"
      #   roles:
      #     - pim/manage
```

---

## `idps`

The module supports two IdP types, controlled by the `provider_type` field:

| provider_type | Terraform resource | When to use |
|---|---|---|
| `oidc` (default) | `zitadel_org_idp_oidc` | Standard OIDC: Google, GitHub, Keycloak — has a discovery endpoint |
| `oauth` | `zitadel_org_idp_oauth` | Non-standard gateway: systems where token/userinfo are on a different domain |

Credentials (`client_id`, `client_secret`) are passed in two ways:

| type | When to use |
|---|---|
| `vault` | Production — the module reads the value from Vault via `vault_path`/`vault_value` |
| `var` | Local stand / testing — the value is passed directly |

### Example: `provider_type = "oidc"` (Google)

```yaml
idps:
  - # name: display name of the IdP (the "Sign in with <name>" button on the login page).
    name: "Google"

    # provider_type: IdP type.
    #   "oidc"  — zitadel_org_idp_oidc: discovery via {issuer}/.well-known/openid-configuration.
    #   "oauth" — zitadel_org_idp_oauth: explicit endpoints (no discovery or different domain).
    # Default: "oidc"
    provider_type: "oidc"

    # issuer: OIDC Issuer URL — REQUIRED when provider_type = "oidc".
    # Zitadel fetches endpoints from {issuer}/.well-known/openid-configuration.
    # Also used for verifying the iss claim in the id_token.
    issuer: "https://accounts.google.com"

    client_id:
      type: "var"
      value: "<google-client-id>"

    # client_secret: SENSITIVE DATA. Goes into terraform state when type = "var".
    # In production always use type = "vault".
    client_secret:
      type: "var"
      value: "<google-client-secret>"

    scopes:
      - openid
      - profile
      - email

    # is_id_token_mapping: where to get user profile claims from.
    # true  — take from id_token (faster, no extra request; Google supports this).
    # false — call the userinfo endpoint after receiving the token (standard path).
    is_id_token_mapping: true

    # use_pkce: enable Proof Key for Code Exchange (RFC 7636).
    # true  — PKCE is required in Authorization Code Flow (protection against code interception).
    # false — PKCE is not used.
    use_pkce: false

    # auto_linking: automatically link to an existing Zitadel user.
    # AUTO_LINKING_OPTION_UNSPECIFIED — don't link automatically (show choice).
    # AUTO_LINKING_OPTION_USERNAME    — link if username matches.
    # AUTO_LINKING_OPTION_EMAIL       — link if email matches (recommended).
    auto_linking: "AUTO_LINKING_OPTION_EMAIL"

    # is_creation_allowed: create a user in Zitadel on first IdP login.
    # true  — user is created automatically (self-registration).
    # false — user must already exist in Zitadel (account linking only).
    is_creation_allowed: true

    # is_linking_allowed: allow linking an IdP account to an existing Zitadel user.
    # true  — user can link an IdP to an existing Zitadel account.
    # false — each IdP account creates a separate user; linking is forbidden.
    is_linking_allowed: true

    # is_auto_creation: automatically create the user without a confirmation screen.
    # false — show a registration confirmation page (recommended).
    # true  — create and authorize immediately, without user confirmation.
    is_auto_creation: false

    # is_auto_update: synchronize profile on every login.
    # true  — profile fields (name, email) are updated from IdP claims on every login.
    # false — profile is updated only on creation.
    is_auto_update: true
```

### Example: `provider_type = "oauth"` — External IdP (production, Vault)

Used when `token_endpoint` / `user_endpoint` are on a different domain than `authorization_endpoint` — OIDC discovery does not apply in this case.

```yaml
idps:
  - name: "External Identity Provider"
    provider_type: "oauth"

    # authorization_endpoint: URI to start the Authorization Code Flow — REQUIRED for provider_type = "oauth".
    authorization_endpoint: "https://idp.example-idp.com/oauth/authorize"

    # token_endpoint: URI for exchanging the authorization code for tokens — REQUIRED for provider_type = "oauth".
    # If the IdP routes through an internal gateway, the domain may differ from authorization_endpoint.
    token_endpoint: "https://idp-gateway.internal.example.com/api/idp-gateway/oidc/token"

    # user_endpoint: URI for fetching profile claims (userinfo) — REQUIRED for provider_type = "oauth".
    user_endpoint: "https://idp-gateway.internal.example.com/api/idp-gateway/oidc/userinfo"

    # id_attribute: field from claims used as the stable unique user ID.
    # Empty string = standard "sub" claim (recommended).
    # Examples: "sub", "email", "preferred_username", "user_id"
    id_attribute: "sub"

    # Credentials from Vault — the module reads the secret using vault_path/vault_value.
    # Pre-create: vault kv put <vault_path> client-id=... client-secret=...
    client_id:
      type: "vault"
      vault_path: "myenv/zitadel/idp/external-idp"  # Vault KV v2 path
      vault_value: "client-id"                        # key within the secret

    client_secret:
      type: "vault"
      vault_path: "myenv/zitadel/idp/external-idp"
      vault_value: "client-secret"

    scopes:
      - openid
      - profile
      - email
      - phone

    use_pkce:     false
    auto_linking: "AUTO_LINKING_OPTION_EMAIL"
    is_creation_allowed: true
    is_linking_allowed:  true
    is_auto_creation:    false
    is_auto_update:      true
```

### Example: `provider_type = "oauth"` — External IdP (local stand, var)

```yaml
idps:
  - name: "External Identity Provider"
    provider_type: "oauth"
    authorization_endpoint: "https://idp.example-idp.com/oauth/authorize"
    token_endpoint: "https://idp.example-idp.com/oauth/token"
    user_endpoint: "https://idp.example-idp.com/oauth/userinfo"
    id_attribute: "sub"

    client_id:
      type: "var"
      value: "<idp-client-id>"

    client_secret:
      type: "var"
      value: "<idp-client-secret>"

    scopes: [openid, profile, email, phone]
    use_pkce:            false
    auto_linking:        "AUTO_LINKING_OPTION_EMAIL"
    is_creation_allowed: true
    is_linking_allowed:  true
    is_auto_creation:    false
    is_auto_update:      true
```

---

## `org_members` and `iam_members`

```yaml
# org_members: users with org-level roles.
# iam_members: users with system IAM roles at the instance level.
#
# User identifier — one of:
#   user_name: machine user name (lookup via Zitadel API, only for machine users)
#   user_id:   numeric Snowflake ID (works for any user, no API lookup)
#
# IMPORTANT: user_name lookup requires the user to already exist in Zitadel
# at the time of terraform plan. If the user is being created in the same run —
# two apply passes are needed: first creates the user, second adds them to members.

org_members:
  # Example: Custom Login UI V2 — full set of permissions for the service.
  # Created as a machine user in machine_users.internal-zitadel-custom-ui.
  - user_name: internal-zitadel-custom-ui
    # roles: list of org-level roles.
    # Allowed values:
    #   ORG_OWNER                     — full access to org settings and users
    #   ORG_OWNER_VIEWER              — view all org settings (read-only)
    #   ORG_USER_MANAGER              — create/modify/delete org users
    #   ORG_USER_PERMISSION_EDITOR    — modify permissions of specific users
    #   ORG_PROJECT_CREATOR           — create new projects in the organization
    #   ORG_PROJECT_PERMISSION_EDITOR — modify project access rights
    #   ORG_SETTINGS_MANAGER          — manage org policies (login policy, password, etc.)
    #   ORG_ADMIN_IMPERSONATOR        — impersonate users with admin rights
    #   ORG_END_USER_IMPERSONATOR     — impersonate regular (end) users
    #   ORG_USER_SELF_MANAGER         — user manages their own profile
    roles:
      - ORG_OWNER
      - ORG_USER_MANAGER
      - ORG_PROJECT_PERMISSION_EDITOR
      - ORG_SETTINGS_MANAGER
      - ORG_USER_PERMISSION_EDITOR
      - ORG_PROJECT_CREATOR
      - ORG_ADMIN_IMPERSONATOR
      - ORG_END_USER_IMPERSONATOR

  # user_id instead of user_name — works without API lookup, stable identifier.
  - user_id: "278965412087654321"
    roles:
      - ORG_PROJECT_CREATOR
      - ORG_PROJECT_PERMISSION_EDITOR

iam_members:
  # Example: Custom Login UI V2 — minimum IAM permissions for Login API.
  # IAM_LOGIN_CLIENT — REQUIRED role for any Custom Login UI.
  - user_name: internal-zitadel-custom-ui
    # roles: list of instance-level IAM roles.
    # Allowed values:
    #   IAM_OWNER                  — full control over the instance: all orgs, settings, users
    #   IAM_OWNER_VIEWER           — view all instance settings (read-only)
    #   IAM_ORG_MANAGER            — manage organizations: create, modify, delete
    #   IAM_USER_MANAGER           — manage users across all instance organizations
    #   IAM_ADMIN_IMPERSONATOR     — impersonate administrators
    #   IAM_END_USER_IMPERSONATOR  — impersonate end users
    #   IAM_LOGIN_CLIENT           — right to call Login API (REQUIRED for Custom Login UI)
    roles:
      - IAM_LOGIN_CLIENT  # required — without this role Login UI cannot call Login API
      - IAM_USER_MANAGER  # manage users across all orgs
      - IAM_ORG_MANAGER   # manage organizations in the instance

  - user_id: "278965412087654321"
    roles:
      - IAM_OWNER
```

---

## `smtp`

```yaml
# smtp: SMTP provider configuration for sending email notifications.
# Instance level — applies to all orgs. If null — SMTP is not configured.
#
# SMTP is required for: verify_email, password_reset, init and other email notifications.
# Without SMTP, Zitadel cannot send emails.
smtp:

  # sender_address: sender email address.
  sender_address: "noreply@example.com"

  # sender_name: display name of the sender in email clients.
  sender_name: "My App"

  # host: SMTP server address in host:port format.
  # Examples: "smtp.gmail.com:587", "mail.example.com:465", "mailpit:1025"
  host: "smtp.gmail.com:587"

  # tls: use TLS when connecting.
  # true  — STARTTLS or SMTPS (recommended for prod).
  # false — plaintext (only for localhost / dev tools like mailpit).
  tls: true

  # user: login for SMTP server authentication (optional).
  user: "smtp-user@gmail.com"

  # password: SMTP password.
  # Two ways to pass it:
  #   type: "var"   — value directly (local stand only)
  #   type: "vault" — module reads from Vault via vault_path/vault_value (recommended for prod)
  password:
    type: "vault"
    vault_path: "myenv/zitadel/smtp"  # Vault KV v2 path
    vault_value: "password"            # key within the secret

  # reply_to_address: reply-to address (if different from sender_address).
  reply_to_address: "support@example.com"

  # description: provider description (displayed in Zitadel UI).
  description: "Production Gmail SMTP"

  # set_active: activate the provider after creation/update.
  # true  — this provider becomes active (used for sending).
  # false — create but do not activate (useful when switching between providers).
  set_active: true
```

### Example: local stand with mailpit

```yaml
# mailpit — dev SMTP sink, intercepts emails without sending.
# UI: http://localhost:8025
smtp:
  sender_address: "noreply@local.dev"
  sender_name: "Zitadel Local"
  host: "mailpit:1025"
  tls: false
  user: ""
  description: "Local mailpit"
  set_active: true
```

---

## `actions`

```yaml
actions:
  # Map key — action name. MUST match the JS function name in script.
  enrichUserFromExternalIdp:

    # script: JavaScript action code. Written inline or via file() in terragrunt.
    # Available modules: zitadel/log, zitadel/http, zitadel/claims, zitadel/user.
    script: |
      function enrichUserFromExternalIdp(ctx, api) {
        // ctx.v1.externalUser.externalIdpId — external IdP ID
        // ctx.v1.providerInfo — data from the external IdP
        // api.v1.user.setMetadata() — set user metadata
        // api.v1.claims.setClaim() — add a claim to the token
      }

    # timeout: maximum script execution time.
    # Go duration format: "10s" = 10 seconds, "1m" = 1 minute, "500ms" = 0.5 seconds.
    timeout: "10s"

    # allowed_to_fail: behavior on script error.
    # true  — action error is logged but does not interrupt the authentication process.
    # false — action error = authentication error (the user will not log in).
    allowed_to_fail: true
```

---

## `flows`

```yaml
flows:
  # One element = one flow_type + trigger_type pair.
  - # flow_type: event type in the authentication chain.
    # Allowed values:
    #   FLOW_TYPE_EXTERNAL_AUTHENTICATION
    #     — Login via an external IdP (OIDC, SAML, etc.).
    #       Used for enriching user data from the external IdP.
    #   FLOW_TYPE_INTERNAL_AUTHENTICATION
    #     — Login via username/password (internal Zitadel authentication).
    #       Used for custom logic on local login.
    #   FLOW_TYPE_CUSTOMISE_TOKEN
    #     — Customize the JWT/OIDC token content before issuing.
    #       Used for adding custom claims from external systems.
    #   FLOW_TYPE_SAML_RESPONSE
    #     — Customize the SAML assertion before sending to the SP.
    #       Used for adding attributes to the SAML response.
    flow_type: FLOW_TYPE_EXTERNAL_AUTHENTICATION

    # trigger_type: the moment the trigger fires within the flow.
    # Allowed values:
    #   TRIGGER_TYPE_POST_AUTHENTICATION
    #     — After successful user authentication (password/IdP verified).
    #       The user has not yet been created in Zitadel (if first login).
    #   TRIGGER_TYPE_PRE_CREATION
    #     — Before creating a new user in Zitadel (first login via IdP).
    #       Can enrich the user profile before saving.
    #   TRIGGER_TYPE_POST_CREATION
    #     — After creating the user in Zitadel.
    #       Can perform actions after registration (send notification, etc.).
    #   TRIGGER_TYPE_PRE_SAML_RESPONSE_CREATION
    #     — Before generating the SAML assertion. Only for FLOW_TYPE_SAML_RESPONSE.
    trigger_type: TRIGGER_TYPE_POST_AUTHENTICATION

    # action_names: list of actions from var.actions to execute when triggered.
    # Executed in list order. All actions must exist in var.actions.
    action_names:
      - enrichUserFromExternalIdp
```

---

## `login_policy`

```yaml
# If login_policy is not set (null) — the org inherits the instance policy.
login_policy:

  # user_login: allow login with username and password.
  # true  — standard username/password form is available.
  # false — login/password form is disabled (only external IdPs or passwordless).
  user_login: true

  # allow_register: allow self-registration.
  # true  — "Register" button on the login page is active.
  # false — registration only via invitation (admin creates user).
  allow_register: true

  # allow_external_idp: allow login via external Identity Providers.
  # true  — "Sign in with Google/GitHub/..." buttons are shown (if IdPs are configured).
  # false — external IdPs are hidden, even if configured in the org.
  allow_external_idp: true

  # force_mfa: require MFA setup for all users.
  # true  — on first login the user must set up at least one 2FA method.
  # false — MFA is optional (user can decline).
  force_mfa: false

  # force_mfa_local_only: enforce MFA only for local authentication.
  # true  — MFA is required only for username/password login.
  #         Login via IdP (if IdP has its own MFA) is exempt.
  # false — force_mfa rule applies to all login methods.
  force_mfa_local_only: false

  # passwordless_type: support for passwordless login (passkeys/WebAuthn/FIDO2).
  # Allowed values:
  #   PASSWORDLESS_TYPE_NOT_ALLOWED — passkeys are forbidden, only password/MFA.
  #   PASSWORDLESS_TYPE_ALLOWED     — passkeys are allowed (YubiKey, Touch ID, Face ID).
  passwordless_type: PASSWORDLESS_TYPE_ALLOWED

  # hide_password_reset: hide the "Forgot password?" link on the login page.
  # true  — link is hidden (for organizations without self-service password reset).
  # false — link is visible (standard behavior).
  hide_password_reset: false

  # allow_domain_discovery: automatically redirect to IdP based on email domain.
  # true  — when a user enters an email with a known domain, they are redirected to the IdP.
  # false — always show the standard login page.
  allow_domain_discovery: false

  # disable_login_with_email: forbid using email as a login.
  # true  — login only by username, not by email.
  # false — login by both username and email is allowed.
  disable_login_with_email: false

  # disable_login_with_phone: forbid using phone as a login.
  disable_login_with_phone: false

  # ignore_unknown_usernames: hide the "user not found" error.
  # true  — show the same message on wrong login as on wrong password.
  #         Protects against username enumeration attacks.
  # false — show an explicit "user does not exist" error.
  ignore_unknown_usernames: true

  # default_redirect_uri: URI to redirect to if not specified in the request.
  # Empty string "" — standard Zitadel behavior (error if redirect_uri is missing).
  default_redirect_uri: ""

  # idps: list of external IdP IDs allowed to log in to this org.
  # Empty list [] — all configured IdPs are allowed.
  # Numeric IDs from Zitadel IdP resources (zitadel_org_idp_oidc, etc.).
  idps: []

  # multi_factors: list of available multi-factor authentication (MFA) methods.
  # Allowed values:
  #   MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION
  #     — FIDO2 U2F (YubiKey, Google Titan Key) with additional verification.
  #       Most phishing-resistant. Hardware key.
  multi_factors:
    - MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION

  # second_factors: list of available second factor (2FA) methods.
  # Allowed values:
  #   SECOND_FACTOR_TYPE_OTP
  #     — Time-based OTP (TOTP): Google Authenticator, Authy, 1Password.
  #       Time-based 6-digit codes. Most common 2FA method.
  #   SECOND_FACTOR_TYPE_U2F
  #     — FIDO2 U2F without additional verification. Hardware key.
  #       Faster than U2F_WITH_VERIFICATION, but less strict.
  #   SECOND_FACTOR_TYPE_OTP_EMAIL
  #     — OTP code sent to the user's email.
  #       Convenient, but less secure (email can be compromised).
  #   SECOND_FACTOR_TYPE_OTP_SMS
  #     — OTP code sent by SMS. Requires an SMS provider configured in Zitadel.
  #       Vulnerable to SIM-swap attacks.
  second_factors:
    - SECOND_FACTOR_TYPE_OTP
    - SECOND_FACTOR_TYPE_U2F

  # Login Behavior & Security — authentication check lifetimes.
  # Go duration format: "240h" = 10 days, "8h" = 8 hours, "0s" = check on every login.
  # Empty string "" = inherit value from the instance (recommended for prod).

  # password_check_lifetime: how long a password check is considered "fresh".
  # If the user logged in with a password — within this time the password
  # is not re-requested (a cached check is used).
  password_check_lifetime: "240h"   # 10 days

  # mfa_init_skip_lifetime: how long a user can defer MFA setup.
  # Applies when force_mfa=true: after the first login the user has this time
  # to set up MFA before Zitadel starts requiring it on every login.
  # "0s" = require MFA setup immediately on first login.
  mfa_init_skip_lifetime: "720h"    # 30 days

  # second_factor_check_lifetime: how long a passed 2FA check remains valid.
  # Within this time Zitadel does not require re-entering 2FA.
  second_factor_check_lifetime: "18h"

  # multi_factor_check_lifetime: how long a passed MFA check remains valid.
  multi_factor_check_lifetime: "12h"

  # external_login_check_lifetime: how long an external IdP session is valid.
  # Controls when Zitadel will require re-authentication via the IdP.
  external_login_check_lifetime: "240h"   # 10 days
```

---

## `password_complexity`

```yaml
# If password_complexity is not set — the org inherits the instance policy.
password_complexity:
  # min_length: minimum password length. Range: 1–72 (bcrypt algorithm limitation).
  # Recommended >= 12 for prod.
  min_length: 12

  # has_uppercase: require at least one uppercase letter (A-Z).
  has_uppercase: true

  # has_lowercase: require at least one lowercase letter (a-z).
  has_lowercase: true

  # has_number: require at least one digit (0-9).
  has_number: true

  # has_symbol: require at least one special character ($, #, !, @, %, ^ etc.).
  has_symbol: true
```

---

## `message_texts`

All fields are the same for each type: `language`, `subject`, `title`, `pre_header`, `greeting`, `text`, `button_text`, `footer_text`.

Supported org-level types:

| Key | Terraform resource | When sent |
|---|---|---|
| `verify_email` | `zitadel_verify_email_message_text` | Email confirmation on registration or address change |
| `password_reset` | `zitadel_password_reset_message_text` | Password reset request ("Forgot password?") |
| `password_change` | `zitadel_password_change_message_text` | Notification of a successful password change |
| `init` | `zitadel_init_message_text` | New account activation (first login, invitation) |
| `verify_email_otp` | `zitadel_verify_email_otp_message_text` | Email OTP code for 2FA (SECOND_FACTOR_TYPE_OTP_EMAIL) |
| `verify_phone` | `zitadel_verify_phone_message_text` | Phone number verification |
| `verify_sms_otp` | `zitadel_verify_sms_otp_message_text` | SMS OTP code for 2FA (SECOND_FACTOR_TYPE_OTP_SMS) |
| `passwordless_registration` | `zitadel_passwordless_registration_message_text` | passkey/FIDO2 registration (PASSWORDLESS_TYPE_ALLOWED) |
| `domain_claimed` | `zitadel_domain_claimed_message_text` | Notification of org link via domain claim |

> **Limitation**: `invite_user` is available at instance level only (`zitadel_default_invite_user_message_text`). No org-level resource in the provider.

```yaml
# If not set — the instance default texts are used.
# Each type is a separate resource; only the needed types need to be specified.
message_texts:

  # Email confirmation on registration or address change.
  verify_email:
    # language: ISO 639-1. Allowed values: en, ru, de, fr, it, ja, ko, nl, pl, pt, zh.
    language: ru
    subject: "Подтвердите ваш email"
    title: "Подтверждение Email"
    pre_header: "Подтверждение email"
    greeting: "Здравствуйте"
    text: "Нажмите кнопку для подтверждения email"
    button_text: "Подтвердить Email"
    footer_text: "Example Company"

  # Password reset — email with the "Forgot password?" link.
  password_reset:
    language: ru
    subject: "Сброс пароля"
    title: "Сброс пароля"
    pre_header: "Запрос на сброс пароля"
    greeting: "Здравствуйте"
    text: "Нажмите кнопку для сброса пароля"
    button_text: "Сбросить пароль"
    footer_text: "Example Company"

  # Notification of successful password change.
  password_change:
    language: ru
    subject: "Ваш пароль изменён"
    title: "Изменение пароля"
    pre_header: "Изменение пароля"
    greeting: "Здравствуйте"
    text: "Пароль вашего аккаунта был успешно изменён"
    button_text: "Подтвердить"
    footer_text: "Example Company"

  # New account activation (first user login, invitation).
  init:
    language: ru
    subject: "Активируйте ваш аккаунт"
    title: "Активация аккаунта"
    pre_header: "Активация аккаунта"
    greeting: "Здравствуйте"
    text: "Нажмите кнопку для активации вашего аккаунта"
    button_text: "Активировать аккаунт"
    footer_text: "Example Company"

  # Email OTP code for second factor (SECOND_FACTOR_TYPE_OTP_EMAIL).
  verify_email_otp:
    language: ru
    subject: "Ваш код подтверждения"
    title: "Email OTP"
    pre_header: "Код подтверждения"
    greeting: "Здравствуйте"
    text: "Ваш одноразовый код:"
    button_text: ""
    footer_text: "Example Company"

  # Phone number verification.
  verify_phone:
    language: ru
    subject: "Подтвердите номер телефона"
    title: "Подтверждение телефона"
    pre_header: "Подтверждение телефона"
    greeting: "Здравствуйте"
    text: "Ваш код подтверждения:"
    button_text: ""
    footer_text: "Example Company"

  # SMS OTP code for second factor (SECOND_FACTOR_TYPE_OTP_SMS).
  # Usually text is the full message; other fields may be empty.
  verify_sms_otp:
    language: ru
    subject: ""
    title: ""
    pre_header: ""
    greeting: ""
    text: "Ваш код Zitadel:"
    button_text: ""
    footer_text: ""

  # passkey/FIDO2 registration (if passwordless_type = PASSWORDLESS_TYPE_ALLOWED).
  passwordless_registration:
    language: ru
    subject: "Зарегистрируйте ключ безопасности"
    title: "Регистрация passkey"
    pre_header: "Регистрация passkey"
    greeting: "Здравствуйте"
    text: "Нажмите кнопку для регистрации ключа безопасности"
    button_text: "Зарегистрировать"
    footer_text: "Example Company"

  # Notification of account link to organization via domain claim.
  domain_claimed:
    language: ru
    subject: "Ваш аккаунт перенесён"
    title: "Перенос аккаунта"
    pre_header: "Аккаунт перенесён в организацию"
    greeting: "Здравствуйте"
    text: "Ваш аккаунт был перенесён в новую организацию. Войдите для подтверждения."
    button_text: "Войти"
    footer_text: "Example Company"
```
