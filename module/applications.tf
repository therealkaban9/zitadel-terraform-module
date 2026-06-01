# ---------------------------------------------------------------------------
# OIDC Applications
# ---------------------------------------------------------------------------

locals {
  # Flat list of applications: { "<project_name>/<app_name>" => { project_name, app } }
  project_applications = {
    for entry in flatten([
      for project_name, project in var.projects : [
        for app in project.applications : {
          key          = "${project_name}/${app.name}"
          project_name = project_name
          app          = app
        }
      ]
    ]) : entry.key => entry
  }
}

# OIDC Application — a client application within a project.
# Generates a client_id (and client_secret for auth_method_type != NONE).
# After creation the application receives a client_id accessible via output.
resource "zitadel_application_oidc" "this" {
  for_each = local.project_applications

  org_id     = local.org_id
  project_id = zitadel_project.this[each.value.project_name].id

  name = each.value.app.name

  redirect_uris             = each.value.app.redirect_uris
  post_logout_redirect_uris = each.value.app.post_logout_redirect_uris
  additional_origins        = each.value.app.additional_origins
  response_types            = each.value.app.response_types
  grant_types               = each.value.app.grant_types
  app_type                  = each.value.app.app_type
  auth_method_type          = each.value.app.auth_method_type
  dev_mode                  = each.value.app.dev_mode
  access_token_type         = each.value.app.access_token_type

  dynamic "login_version" {
    for_each = each.value.app.login_version != null ? [each.value.app.login_version] : []
    content {
      login_v1 = login_version.value.login_v1

      dynamic "login_v2" {
        for_each = login_version.value.login_v2 != null ? [login_version.value.login_v2] : []
        content {
          base_uri = login_v2.value.base_uri
        }
      }
    }
  }
}
