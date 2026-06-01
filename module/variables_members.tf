# ---------------------------------------------------------------------------
# Organization members and IAM instance members
# ---------------------------------------------------------------------------

# Allowed organization-level roles:
#   ORG_OWNER                    — full access to the organization
#   ORG_OWNER_VIEWER             — view organization settings (read-only)
#   ORG_USER_MANAGER             — manage organization users
#   ORG_USER_PERMISSION_EDITOR   — edit user permissions
#   ORG_PROJECT_CREATOR          — create projects in the organization
#   ORG_PROJECT_PERMISSION_EDITOR — edit project permissions
#   ORG_SETTINGS_MANAGER         — manage organization settings (login policy, etc.)
#   ORG_ADMIN_IMPERSONATOR       — impersonate administrators
#   ORG_END_USER_IMPERSONATOR    — impersonate end users
#   ORG_USER_SELF_MANAGER        — user manages their own profile

variable "org_members" {
  description = <<-EOT
    List of Zitadel organization members with organization-level roles.

    User identifier: user_id (numeric) or user_name (lookup by name).
    user_name works only for machine users via data.zitadel_machine_users.
    For human users use user_id.

    Allowed roles (prefix ORG_):
      ORG_OWNER, ORG_OWNER_VIEWER, ORG_USER_MANAGER, ORG_USER_PERMISSION_EDITOR,
      ORG_PROJECT_CREATOR, ORG_PROJECT_PERMISSION_EDITOR, ORG_SETTINGS_MANAGER,
      ORG_ADMIN_IMPERSONATOR, ORG_END_USER_IMPERSONATOR, ORG_USER_SELF_MANAGER

    Example:
      org_members = [
        {
          user_name = "custom-login-ui"
          roles     = ["ORG_OWNER", "ORG_USER_MANAGER", "ORG_SETTINGS_MANAGER"]
        },
        {
          user_id = "278965412087654321"
          roles   = ["ORG_PROJECT_CREATOR", "ORG_PROJECT_PERMISSION_EDITOR"]
        }
      ]
  EOT
  type = list(object({
    # Numeric user ID (alternative to user_name)
    user_id = optional(string, "")
    # Username for lookup via API (machine users only)
    user_name = optional(string, "")
    # List of organization-level roles
    roles = list(string)
  }))
  default = []

  validation {
    condition = alltrue([
      for m in var.org_members : m.user_id != "" || m.user_name != ""
    ])
    error_message = "Each org_member must have either user_id or user_name."
  }

  validation {
    condition = alltrue([
      for m in var.org_members : m.user_id == "" || can(regex("^[0-9]+$", m.user_id))
    ])
    error_message = "user_id in org_members must be a numeric Zitadel ID (if provided)."
  }

  validation {
    condition = alltrue(flatten([
      for m in var.org_members : [
        for r in m.roles : contains([
          "ORG_OWNER", "ORG_OWNER_VIEWER", "ORG_USER_MANAGER",
          "ORG_USER_PERMISSION_EDITOR", "ORG_PROJECT_CREATOR",
          "ORG_PROJECT_PERMISSION_EDITOR", "ORG_SETTINGS_MANAGER",
          "ORG_ADMIN_IMPERSONATOR", "ORG_END_USER_IMPERSONATOR",
          "ORG_USER_SELF_MANAGER",
        ], r)
      ]
    ]))
    error_message = "Allowed org_members roles: ORG_OWNER, ORG_OWNER_VIEWER, ORG_USER_MANAGER, ORG_USER_PERMISSION_EDITOR, ORG_PROJECT_CREATOR, ORG_PROJECT_PERMISSION_EDITOR, ORG_SETTINGS_MANAGER, ORG_ADMIN_IMPERSONATOR, ORG_END_USER_IMPERSONATOR, ORG_USER_SELF_MANAGER."
  }

  validation {
    condition = alltrue([
      for m in var.org_members : length(m.roles) >= 1
    ])
    error_message = "Each org_member must have at least one role."
  }
}

variable "iam_members" {
  description = <<-EOT
    List of Zitadel instance IAM members with system-level roles.

    User identifier: user_id (numeric) or user_name (lookup by name).
    user_name works only for machine users via data.zitadel_machine_users.

    Allowed roles (prefix IAM_):
      IAM_OWNER, IAM_OWNER_VIEWER, IAM_ORG_MANAGER,
      IAM_USER_MANAGER, IAM_ADMIN_IMPERSONATOR,
      IAM_END_USER_IMPERSONATOR, IAM_LOGIN_CLIENT

    Example:
      iam_members = [
        {
          user_name = "custom-login-ui"
          roles     = ["IAM_LOGIN_CLIENT", "IAM_USER_MANAGER"]
        },
        {
          user_id = "278965412087654321"
          roles   = ["IAM_OWNER"]
        }
      ]
  EOT
  type = list(object({
    user_id   = optional(string, "")
    user_name = optional(string, "")
    roles     = list(string)
  }))
  default = []

  validation {
    condition = alltrue([
      for m in var.iam_members : m.user_id != "" || m.user_name != ""
    ])
    error_message = "Each iam_member must have either user_id or user_name."
  }

  validation {
    condition = alltrue([
      for m in var.iam_members : m.user_id == "" || can(regex("^[0-9]+$", m.user_id))
    ])
    error_message = "user_id in iam_members must be a numeric Zitadel ID (if provided)."
  }

  validation {
    condition = alltrue(flatten([
      for m in var.iam_members : [
        for r in m.roles : contains([
          "IAM_OWNER", "IAM_OWNER_VIEWER", "IAM_ORG_MANAGER",
          "IAM_USER_MANAGER", "IAM_ADMIN_IMPERSONATOR",
          "IAM_END_USER_IMPERSONATOR", "IAM_LOGIN_CLIENT",
        ], r)
      ]
    ]))
    error_message = "Allowed iam_members roles: IAM_OWNER, IAM_OWNER_VIEWER, IAM_ORG_MANAGER, IAM_USER_MANAGER, IAM_ADMIN_IMPERSONATOR, IAM_END_USER_IMPERSONATOR, IAM_LOGIN_CLIENT."
  }
}
