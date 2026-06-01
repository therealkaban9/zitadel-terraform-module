# ---------------------------------------------------------------------------
# Projects + Project Roles
# ---------------------------------------------------------------------------

# Zitadel projects — containers for roles and applications.
# Each project belongs to the organization local.org_id.
resource "zitadel_project" "this" {
  for_each = var.projects

  org_id = local.org_id
  name   = each.key

  # Require a project grant to be present during user authorization
  has_project_check = each.value.has_project_check

  # Enable role assertion in the access token
  project_role_assertion = each.value.project_role_assertion

  # Require at least one role in the project during authorization
  project_role_check = each.value.project_role_check
}

# Project roles — used in user_grant to assign permissions to machine users.
# Resource key: "<project_name>/<role_key>"
resource "zitadel_project_role" "this" {
  # Flatten the nested list of roles into a flat for_each
  for_each = {
    for entry in flatten([
      for project_name, project in var.projects : [
        for role in project.roles : {
          key          = "${project_name}/${role.key}"
          project_name = project_name
          role_key     = role.key
          display_name = role.display_name
          group        = role.group
        }
      ]
    ]) : entry.key => entry
  }

  org_id     = local.org_id
  project_id = zitadel_project.this[each.value.project_name].id

  role_key     = each.value.role_key
  display_name = each.value.display_name
  group        = each.value.group != "" ? each.value.group : null
}

# ---------------------------------------------------------------------------
# Project Grants (delegating a project to a partner organization)
# ---------------------------------------------------------------------------

# Resource key: "<project_name>/<granted_org_id>"
resource "zitadel_project_grant" "this" {
  for_each = {
    for g in var.project_grants : "${g.project_name}/${g.granted_org_id}" => g
  }

  org_id         = local.org_id
  project_id     = zitadel_project.this[each.value.project_name].id
  granted_org_id = each.value.granted_org_id
  role_keys      = toset(each.value.role_keys)

  lifecycle {
    precondition {
      condition     = contains(keys(var.projects), each.value.project_name)
      error_message = "project_grants[].project_name '${each.value.project_name}' not found in var.projects. Available projects: [${join(", ", keys(var.projects))}]."
    }
  }
}
