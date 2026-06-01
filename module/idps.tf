# ---------------------------------------------------------------------------
# OIDC Identity Providers
# ---------------------------------------------------------------------------

locals {
  # Unique vault_path values across all IdPs (client_id + client_secret)
  idp_vault_paths = toset(flatten([
    for idp in var.idps : concat(
      idp.client_id.type == "vault" ? [idp.client_id.vault_path] : [],
      idp.client_secret.type == "vault" ? [idp.client_secret.vault_path] : [],
    )
  ]))

  # Resolved credentials: final client_id / client_secret strings for each IdP
  idp_credentials = {
    for idp in var.idps : idp.name => {
      client_id = idp.client_id.type == "vault" ? (
        data.vault_generic_secret.idp_creds[idp.client_id.vault_path].data[idp.client_id.vault_value]
      ) : idp.client_id.value
      client_secret = idp.client_secret.type == "vault" ? (
        data.vault_generic_secret.idp_creds[idp.client_secret.vault_path].data[idp.client_secret.vault_value]
      ) : idp.client_secret.value
    }
  }
}

# Read secrets from Vault for all IdPs where type = "vault"
data "vault_generic_secret" "idp_creds" {
  for_each = local.idp_vault_paths
  path     = each.value
}

# Org-level OIDC IdP — external authentication provider for the organization.
# Allows users to log in via Google, GitHub, and other standard OIDC providers.
# After creating the IdP its ID is available via output idp_ids and can be added
# to login_policy.idps to restrict allowed providers.
resource "zitadel_org_idp_oidc" "this" {
  for_each = { for idp in var.idps : idp.name => idp if idp.provider_type == "oidc" }

  org_id = local.org_id
  name   = each.value.name

  client_id     = local.idp_credentials[each.key].client_id
  client_secret = local.idp_credentials[each.key].client_secret

  issuer              = each.value.issuer
  scopes              = each.value.scopes
  is_id_token_mapping = each.value.is_id_token_mapping
  use_pkce            = each.value.use_pkce
  auto_linking        = each.value.auto_linking

  is_creation_allowed = each.value.is_creation_allowed
  is_linking_allowed  = each.value.is_linking_allowed
  is_auto_creation    = each.value.is_auto_creation
  is_auto_update      = each.value.is_auto_update
}

# Org-level OAuth IdP — providers with explicit endpoints (non-standard gateways).
# Used when the token/userinfo endpoint is on a different domain from the authorization endpoint.
resource "zitadel_org_idp_oauth" "this" {
  for_each = { for idp in var.idps : idp.name => idp if idp.provider_type == "oauth" }

  org_id = local.org_id
  name   = each.value.name

  client_id     = local.idp_credentials[each.key].client_id
  client_secret = local.idp_credentials[each.key].client_secret

  authorization_endpoint = each.value.authorization_endpoint
  token_endpoint         = each.value.token_endpoint
  user_endpoint          = each.value.user_endpoint
  id_attribute           = each.value.id_attribute
  scopes                 = each.value.scopes
  use_pkce               = each.value.use_pkce
  auto_linking           = each.value.auto_linking

  is_creation_allowed = each.value.is_creation_allowed
  is_linking_allowed  = each.value.is_linking_allowed
  is_auto_creation    = each.value.is_auto_creation
  is_auto_update      = each.value.is_auto_update
}
