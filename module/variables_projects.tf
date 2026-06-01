# ---------------------------------------------------------------------------
# Projects and Roles
# ---------------------------------------------------------------------------

variable "projects" {
  description = <<-EOT
    Map of Zitadel projects and their roles.
    The map key is the project name (used as the display name).

    Example:
      projects = {
        "PlatformA Partners" = {
          has_project_check = true
          roles = [
            { key = "pim/manage", display_name = "PIM Manager", group = "platform" },
            { key = "lis/manage", display_name = "LIS Manager" }
          ]
          applications = [
            {
              name             = "partner-portal"
              redirect_uris    = ["https://portal.example.com/auth/callback"]
              grant_types      = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
              app_type         = "OIDC_APP_TYPE_WEB"
              auth_method_type = "OIDC_AUTH_METHOD_TYPE_BASIC"
            }
          ]
        }
      }
  EOT
  type = map(object({
    # Requires a project grant to be present during authorization (recommended true for prod)
    has_project_check = optional(bool, true)
    # Enables role assertion in the access token
    project_role_assertion = optional(bool, false)
    # Requires at least one role in the project during authorization
    project_role_check = optional(bool, false)

    roles = optional(list(object({
      # Unique role key (used in authorizations). Recommended format: "domain/action"
      key = string
      # Human-readable role name
      display_name = string
      # Role group for grouping in the UI (optional)
      group = optional(string, "")
    })), [])

    # OIDC applications for the project (client_id/client_secret for web/native/SPA clients)
    applications = optional(list(object({
      # Application name (displayed in the Zitadel UI)
      name = string

      # URI to redirect to after successful authentication
      redirect_uris = optional(list(string), [])
      # URI to redirect to after logout (clears the session on the application side)
      post_logout_redirect_uris = optional(list(string), [])
      # Additional allowed origins for CORS (in addition to those in redirect_uris)
      additional_origins = optional(list(string), [])

      # Allowed response_types values:
      #   OIDC_RESPONSE_TYPE_CODE        — Authorization Code Flow (recommended for web)
      #   OIDC_RESPONSE_TYPE_ID_TOKEN    — Implicit Flow: id_token only (for SPAs without a server)
      #   OIDC_RESPONSE_TYPE_TOKEN       — Implicit Flow: access_token only (legacy, not recommended)
      response_types = optional(list(string), ["OIDC_RESPONSE_TYPE_CODE"])

      # Allowed grant_types values:
      #   OIDC_GRANT_TYPE_AUTHORIZATION_CODE — primary flow: code → token exchange (recommended)
      #   OIDC_GRANT_TYPE_IMPLICIT           — deprecated implicit flow (not recommended)
      #   OIDC_GRANT_TYPE_REFRESH_TOKEN      — token refresh without re-authentication
      #   OIDC_GRANT_TYPE_DEVICE_CODE        — for browserless devices (TV, CLI)
      #   OIDC_GRANT_TYPE_TOKEN_EXCHANGE     — token exchange between services (RFC 8693)
      grant_types = optional(list(string), ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE"])

      # Allowed app_type values:
      #   OIDC_APP_TYPE_WEB         — web application with a server (can store client_secret)
      #   OIDC_APP_TYPE_USER_AGENT  — SPA/browser application (public client, no secret)
      #   OIDC_APP_TYPE_NATIVE      — mobile/desktop application (public client)
      app_type = optional(string, "OIDC_APP_TYPE_WEB")

      # Allowed auth_method_type values:
      #   OIDC_AUTH_METHOD_TYPE_BASIC           — HTTP Basic Auth (client_id:secret in header)
      #   OIDC_AUTH_METHOD_TYPE_POST            — client_id/secret in POST request body
      #   OIDC_AUTH_METHOD_TYPE_NONE            — no client authentication (public client: SPA, native)
      #   OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT — JWT signed with a private key (most secure)
      auth_method_type = optional(string, "OIDC_AUTH_METHOD_TYPE_BASIC")

      # true — disables HTTPS check in redirect_uris (for local development only!)
      dev_mode = optional(bool, false)

      # Allowed access_token_type values:
      #   OIDC_TOKEN_TYPE_BEARER — opaque token; requires introspection endpoint for validation
      #   OIDC_TOKEN_TYPE_JWT    — self-signed JWT; validated locally without a request to Zitadel
      access_token_type = optional(string, "OIDC_TOKEN_TYPE_BEARER")

      # Login UI version for this application (null = inherit from instance).
      # login_v1: true  — force Login V1
      # login_v2: {}    — force Login V2 (Next.js)
      #   base_uri      — custom Login V2 URL (empty = use the instance default)
      login_version = optional(object({
        login_v1 = optional(bool)
        login_v2 = optional(object({
          base_uri = optional(string, "")
        }))
      }))
    })), [])
  }))
  default = {}

  validation {
    condition = alltrue([
      for name, _ in var.projects : length(name) >= 1 && length(name) <= 200
    ])
    error_message = "Project name must be between 1 and 200 characters."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for r in p.roles : length(r.key) >= 1 && length(r.key) <= 200
      ]
    ]))
    error_message = "Role key must be between 1 and 200 characters."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for r in p.roles : length(r.display_name) >= 1 && length(r.display_name) <= 200
      ]
    ]))
    error_message = "Role display_name must be between 1 and 200 characters."
  }

  # ---------------------------------------------------------------------------
  # Validations: applications[]
  # ---------------------------------------------------------------------------

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications : [
          length(app.name) >= 1
        ]
      ]
    ]))
    error_message = "applications[].name must not be empty."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications : [
          for rt in app.response_types :
          contains([
            "OIDC_RESPONSE_TYPE_CODE",
            "OIDC_RESPONSE_TYPE_ID_TOKEN",
            "OIDC_RESPONSE_TYPE_TOKEN",
          ], rt)
        ]
      ]
    ]))
    error_message = "applications[].response_types: allowed values are OIDC_RESPONSE_TYPE_CODE, OIDC_RESPONSE_TYPE_ID_TOKEN, OIDC_RESPONSE_TYPE_TOKEN."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications : [
          for gt in app.grant_types :
          contains([
            "OIDC_GRANT_TYPE_AUTHORIZATION_CODE",
            "OIDC_GRANT_TYPE_IMPLICIT",
            "OIDC_GRANT_TYPE_REFRESH_TOKEN",
            "OIDC_GRANT_TYPE_DEVICE_CODE",
            "OIDC_GRANT_TYPE_TOKEN_EXCHANGE",
          ], gt)
        ]
      ]
    ]))
    error_message = "applications[].grant_types: allowed values are OIDC_GRANT_TYPE_AUTHORIZATION_CODE, OIDC_GRANT_TYPE_IMPLICIT, OIDC_GRANT_TYPE_REFRESH_TOKEN, OIDC_GRANT_TYPE_DEVICE_CODE, OIDC_GRANT_TYPE_TOKEN_EXCHANGE."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications :
        contains([
          "OIDC_APP_TYPE_WEB",
          "OIDC_APP_TYPE_USER_AGENT",
          "OIDC_APP_TYPE_NATIVE",
        ], app.app_type)
      ]
    ]))
    error_message = "applications[].app_type: allowed values are OIDC_APP_TYPE_WEB, OIDC_APP_TYPE_USER_AGENT, OIDC_APP_TYPE_NATIVE."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications :
        contains([
          "OIDC_AUTH_METHOD_TYPE_BASIC",
          "OIDC_AUTH_METHOD_TYPE_POST",
          "OIDC_AUTH_METHOD_TYPE_NONE",
          "OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT",
        ], app.auth_method_type)
      ]
    ]))
    error_message = "applications[].auth_method_type: allowed values are OIDC_AUTH_METHOD_TYPE_BASIC, OIDC_AUTH_METHOD_TYPE_POST, OIDC_AUTH_METHOD_TYPE_NONE, OIDC_AUTH_METHOD_TYPE_PRIVATE_KEY_JWT."
  }

  validation {
    condition = alltrue(flatten([
      for name, p in var.projects : [
        for app in p.applications :
        contains([
          "OIDC_TOKEN_TYPE_BEARER",
          "OIDC_TOKEN_TYPE_JWT",
        ], app.access_token_type)
      ]
    ]))
    error_message = "applications[].access_token_type: allowed values are OIDC_TOKEN_TYPE_BEARER, OIDC_TOKEN_TYPE_JWT."
  }
}

# ---------------------------------------------------------------------------
# Project Grants (delegating projects to other organizations)
# ---------------------------------------------------------------------------

variable "project_grants" {
  description = <<-EOT
    List of project grants to other organizations (cross-org federation).
    Allows the owner organization to delegate access to a project to a partner org.

    Scenario: "Example Organization" owns the project "PlatformA Partners" and grants
    the partner org the ability to assign its users roles in that project.

    Example:
      project_grants = [
        {
          project_name   = "PlatformA Partners"
          granted_org_id = "456789012345678901"
          role_keys      = ["api/service-a/manage", "api/service-b/manage"]
        }
      ]
  EOT
  type = list(object({
    # Project name (MUST exist in var.projects)
    project_name = string
    # Numeric ID of the recipient organization (Snowflake ID)
    granted_org_id = string
    # Project roles available for assignment to users in the granted org.
    # Empty list [] — all project roles are delegated.
    role_keys = optional(list(string), [])
  }))
  default = []

  validation {
    condition = alltrue([
      for g in var.project_grants : length(g.project_name) >= 1
    ])
    error_message = "project_grants[].project_name must not be empty."
  }

  validation {
    condition = alltrue([
      for g in var.project_grants : can(regex("^[0-9]+$", g.granted_org_id))
    ])
    error_message = "project_grants[].granted_org_id must be a numeric Zitadel Snowflake ID."
  }
}
