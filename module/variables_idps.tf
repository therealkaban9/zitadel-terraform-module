# ---------------------------------------------------------------------------
# Identity Providers (IdP) — external authentication providers
# ---------------------------------------------------------------------------

variable "idps" {
  description = <<-EOT
    List of Identity Providers at the organization level.
    Supports two types (provider_type):
      "oidc"  — zitadel_org_idp_oidc:  discovery via issuer URL (Google, GitHub, standard OIDC)
      "oauth" — zitadel_org_idp_oauth: explicit endpoints (non-standard gateways)

    Credentials (client_id, client_secret) are set in two ways:

    type = "vault" — the module reads the value from Vault itself:
      client_id = {
        type        = "vault"
        vault_path  = "myenv/zitadel/idp/external-idp"
        vault_value = "client-id"
      }

    type = "var" — the value is passed directly:
      client_id = {
        type  = "var"
        value = "my-client-id"
      }

    After creating the IdP its ID is available via output idp_ids.
    Add the ID to login_policy.idps to restrict allowed providers.
  EOT

  type = list(object({
    # IdP display name in the Zitadel UI ("Sign in with <name>" button)
    name = string

    # Provider type:
    #   "oidc"  — zitadel_org_idp_oidc:  issuer only, endpoints via OIDC discovery
    #   "oauth" — zitadel_org_idp_oauth: explicit endpoints (needed when token/userinfo are on a different domain)
    provider_type = optional(string, "oidc")

    # -----------------------------------------------------------------------
    # Credentials — two ways to pass them:
    #   type = "vault" — module reads from Vault via data.vault_generic_secret
    #   type = "var"   — value is passed directly
    # -----------------------------------------------------------------------
    client_id = object({
      type        = string
      value       = optional(string, "")
      vault_path  = optional(string, "")
      vault_value = optional(string, "")
    })
    client_secret = object({
      type        = string
      value       = optional(string, "")
      vault_path  = optional(string, "")
      vault_value = optional(string, "")
    })

    # -----------------------------------------------------------------------
    # provider_type = "oidc": issuer is required
    # -----------------------------------------------------------------------
    # OIDC Issuer URL — discovery via {issuer}/.well-known/openid-configuration
    issuer = optional(string, "")

    # Get profile claims from id_token (true) or userinfo endpoint (false)
    is_id_token_mapping = optional(bool, false)

    # -----------------------------------------------------------------------
    # provider_type = "oauth": explicit endpoints are required
    # -----------------------------------------------------------------------
    authorization_endpoint = optional(string, "")
    token_endpoint         = optional(string, "")
    user_endpoint          = optional(string, "")

    # Field from claims used as stable unique user ID (empty = "sub")
    id_attribute = optional(string, "")

    # -----------------------------------------------------------------------
    # Common fields for both types
    # -----------------------------------------------------------------------
    scopes = optional(list(string), ["openid", "profile", "email"])

    use_pkce = optional(bool, false)

    # AUTO_LINKING_OPTION_UNSPECIFIED | AUTO_LINKING_OPTION_USERNAME | AUTO_LINKING_OPTION_EMAIL
    auto_linking = optional(string, "AUTO_LINKING_OPTION_UNSPECIFIED")

    is_creation_allowed = optional(bool, true)
    is_linking_allowed  = optional(bool, true)
    is_auto_creation    = optional(bool, false)
    is_auto_update      = optional(bool, true)
  }))

  default = []

  validation {
    condition = alltrue([
      for idp in var.idps : length(idp.name) >= 1 && length(idp.name) <= 200
    ])
    error_message = "idps[].name must be between 1 and 200 characters."
  }

  validation {
    condition = alltrue([
      for idp in var.idps : contains(["oidc", "oauth"], idp.provider_type)
    ])
    error_message = "idps[].provider_type must be 'oidc' or 'oauth'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.provider_type != "oidc" || length(idp.issuer) >= 1
    ])
    error_message = "idps[].issuer is required when provider_type = 'oidc'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.provider_type != "oauth" || (
        length(idp.authorization_endpoint) >= 1 &&
        length(idp.token_endpoint) >= 1 &&
        length(idp.user_endpoint) >= 1
      )
    ])
    error_message = "idps[].authorization_endpoint, token_endpoint, user_endpoint are required when provider_type = 'oauth'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps : contains(["vault", "var"], idp.client_id.type)
    ])
    error_message = "idps[].client_id.type must be 'vault' or 'var'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps : contains(["vault", "var"], idp.client_secret.type)
    ])
    error_message = "idps[].client_secret.type must be 'vault' or 'var'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.client_id.type != "var" || length(idp.client_id.value) >= 1
    ])
    error_message = "idps[].client_id.value must not be empty when type = 'var'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.client_id.type != "vault" || (
        length(idp.client_id.vault_path) >= 1 && length(idp.client_id.vault_value) >= 1
      )
    ])
    error_message = "idps[].client_id.vault_path and vault_value are required when type = 'vault'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.client_secret.type != "var" || length(idp.client_secret.value) >= 1
    ])
    error_message = "idps[].client_secret.value must not be empty when type = 'var'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps :
      idp.client_secret.type != "vault" || (
        length(idp.client_secret.vault_path) >= 1 && length(idp.client_secret.vault_value) >= 1
      )
    ])
    error_message = "idps[].client_secret.vault_path and vault_value are required when type = 'vault'."
  }

  validation {
    condition = alltrue([
      for idp in var.idps : contains(idp.scopes, "openid")
    ])
    error_message = "idps[].scopes must contain 'openid' (OIDC requirement)."
  }

  validation {
    condition = alltrue([
      for idp in var.idps : contains([
        "AUTO_LINKING_OPTION_UNSPECIFIED",
        "AUTO_LINKING_OPTION_USERNAME",
        "AUTO_LINKING_OPTION_EMAIL",
      ], idp.auto_linking)
    ])
    error_message = "idps[].auto_linking must be: AUTO_LINKING_OPTION_UNSPECIFIED | AUTO_LINKING_OPTION_USERNAME | AUTO_LINKING_OPTION_EMAIL."
  }

  # IdP names are unique — used as the for_each key
  validation {
    condition     = length(var.idps) == length(toset([for idp in var.idps : idp.name]))
    error_message = "idps[].name values must be unique."
  }
}
