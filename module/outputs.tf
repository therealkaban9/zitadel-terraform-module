# ---------------------------------------------------------------------------
# Organization
# ---------------------------------------------------------------------------

output "org_id" {
  description = "Numeric Zitadel organization ID. Matches var.org_id if set, otherwise the ID of the created organization."
  value       = local.org_id
}

# ---------------------------------------------------------------------------
# Projects
# ---------------------------------------------------------------------------

output "project_ids" {
  description = "Map of project names to their numeric IDs in Zitadel."
  value = {
    for name, p in zitadel_project.this : name => p.id
  }
}

output "project_grant_ids" {
  description = "Map of project grant keys (<project_name>/<granted_org_id>) to their IDs in Zitadel."
  value = {
    for key, g in zitadel_project_grant.this : key => g.id
  }
}

# ---------------------------------------------------------------------------
# Machine Users
# ---------------------------------------------------------------------------

output "machine_user_ids" {
  description = "Map of machine user names to their numeric IDs in Zitadel."
  value = {
    for name, u in zitadel_machine_user.this : name => u.id
  }
}

output "machine_user_client_ids" {
  description = "Map of machine user names to their client_id (only for with_secret=true). Sensitive data."
  sensitive   = true
  value = {
    for name, u in zitadel_machine_user.this : name => u.client_id
    if u.with_secret == true
  }
}

# ---------------------------------------------------------------------------
# Applications
# ---------------------------------------------------------------------------

output "application_ids" {
  description = "Map of application keys (<project>/<name>) to their client_id in Zitadel."
  sensitive   = true
  value = {
    for key, app in zitadel_application_oidc.this : key => app.client_id
  }
}

# ---------------------------------------------------------------------------
# Identity Providers
# ---------------------------------------------------------------------------

output "idp_ids" {
  description = "Map of IdP names to their numeric IDs in Zitadel. Used in login_policy.idps to restrict available providers."
  value = merge(
    { for name, idp in zitadel_org_idp_oidc.this : name => idp.id },
    { for name, idp in zitadel_org_idp_oauth.this : name => idp.id },
  )
}

# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------

output "action_ids" {
  description = "Map of action names to their numeric IDs in Zitadel."
  value = {
    for name, a in zitadel_action.this : name => a.id
  }
}

# ---------------------------------------------------------------------------
# Vault
# ---------------------------------------------------------------------------

output "vault_secret_paths" {
  description = "Map of machine user names to the Vault paths where their client secret is stored."
  value = {
    for name, s in vault_generic_secret.machine_user_secret : name => s.path
  }
}

output "vault_pat_paths" {
  description = "Map of machine user names to the Vault paths where their Personal Access Token is stored."
  value = {
    for name, s in vault_generic_secret.machine_user_pat : name => s.path
  }
}
