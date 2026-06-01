# ---------------------------------------------------------------------------
# Org Members + Instance (IAM) Members
# ---------------------------------------------------------------------------

# Look up a machine user by name — only for user_names not present in var.machine_users.
# If user_name is in var.machine_users — use zitadel_machine_user.this[name].id
# (creates the correct dependency and does not require the user to pre-exist).
data "zitadel_machine_users" "org_by_name" {
  for_each = {
    for m in var.org_members : m.user_name => m
    if m.user_name != "" && !contains(keys(var.machine_users), m.user_name)
  }

  org_id           = local.org_id
  user_name        = each.key
  user_name_method = "TEXT_QUERY_METHOD_EQUALS"
}

data "zitadel_machine_users" "iam_by_name" {
  for_each = {
    for m in var.iam_members : m.user_name => m
    if m.user_name != "" && !contains(keys(var.machine_users), m.user_name)
  }

  org_id           = local.org_id
  user_name        = each.key
  user_name_method = "TEXT_QUERY_METHOD_EQUALS"
}

locals {
  # Resolve user_id in three ways (in order of priority):
  # 1. user_id provided directly                → use as-is
  # 2. user_name is in var.machine_users        → zitadel_machine_user.this[name].id
  #                                               (dependency, "known after apply" on 1st apply)
  # 3. user_name NOT in var.machine_users       → look up via data source
  #                                               (user must already exist in Zitadel)
  # If the data source returns an empty list → try() yields "", precondition gives a clear error.
  org_member_resolved = {
    for m in var.org_members :
    (m.user_name != "" ? m.user_name : m.user_id) => {
      user_id = (
        m.user_id != "" ? m.user_id :
        contains(keys(var.machine_users), m.user_name) ? zitadel_machine_user.this[m.user_name].id :
        try(one(data.zitadel_machine_users.org_by_name[m.user_name].user_ids), "")
      )
      roles = m.roles
    }
  }

  iam_member_resolved = {
    for m in var.iam_members :
    (m.user_name != "" ? m.user_name : m.user_id) => {
      user_id = (
        m.user_id != "" ? m.user_id :
        contains(keys(var.machine_users), m.user_name) ? zitadel_machine_user.this[m.user_name].id :
        try(one(data.zitadel_machine_users.iam_by_name[m.user_name].user_ids), "")
      )
      roles = m.roles
    }
  }
}

# Org Members — users with roles at the organization level.
resource "zitadel_org_member" "this" {
  for_each = local.org_member_resolved

  org_id  = local.org_id
  user_id = each.value.user_id
  roles   = each.value.roles

  lifecycle {
    precondition {
      condition     = each.value.user_id != ""
      error_message = "org_member '${each.key}': user not found in Zitadel. Add them to machine_users (for automatic dependency) or provide user_id directly instead of user_name."
    }
  }
}

# Instance Members — users with roles at the Zitadel instance level (IAM).
resource "zitadel_instance_member" "this" {
  for_each = local.iam_member_resolved

  user_id = each.value.user_id
  roles   = each.value.roles

  lifecycle {
    precondition {
      condition     = each.value.user_id != ""
      error_message = "iam_member '${each.key}': user not found in Zitadel. Add them to machine_users (for automatic dependency) or provide user_id directly instead of user_name."
    }
  }
}
