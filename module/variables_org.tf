# ---------------------------------------------------------------------------
# Root organization and Vault parameters
# ---------------------------------------------------------------------------

variable "org_id" {
  description = <<-EOT
    ID of an existing Zitadel organization. Mutually exclusive with org_name.
    If set — the module operates on this organization without creating it.
    If not set — org_name is required to create a new organization.
    Format: numeric string (Snowflake ID).
  EOT
  type    = string
  default = ""

  validation {
    condition     = var.org_id == "" || can(regex("^[0-9]+$", var.org_id))
    error_message = "org_id must contain only digits (numeric Zitadel Snowflake ID)."
  }
}

variable "org_name" {
  description = <<-EOT
    Name of the new Zitadel organization to create. Mutually exclusive with org_id.
    If set — the module creates the organization via zitadel_org and uses its ID.
    If not set — org_id of an existing organization is required.

    Example: org_name = "Example Organization"
  EOT
  type    = string
  default = ""
}

variable "vault_base_path" {
  description = <<-EOT
    Base path in Vault for storing machine user client secrets.
    Final path: <vault_base_path>/<user_name>/client-secret
    Example: "myenv/zitadel/internal-users"
  EOT
  type    = string
  default = ""

  validation {
    condition     = var.vault_base_path == "" || !can(regex("/$", var.vault_base_path))
    error_message = "vault_base_path must not end with '/'."
  }
}

variable "smtp" {
  description = <<-EOT
    SMTP provider configuration for sending email notifications (instance level).
    If null — SMTP is not configured.

    Example:
      smtp = {
        sender_address = "noreply@example.com"
        sender_name    = "My App"
        host           = "smtp.example.com:587"
        tls            = true
        user           = "smtp-user"
        password       = { type = "var", value = "s3cr3t" }
        reply_to_address = "support@example.com"
        description    = "Main SMTP provider"
        set_active     = true
      }
  EOT
  type = object({
    sender_address = string
    sender_name    = string
    host           = string
    tls            = optional(bool, true)
    user           = optional(string, "")
    password = optional(object({
      type        = string
      value       = optional(string, "")
      vault_path  = optional(string, "")
      vault_value = optional(string, "")
    }))
    reply_to_address = optional(string, "")
    description      = optional(string, "")
    set_active       = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.smtp == null || length(var.smtp.sender_address) >= 1
    error_message = "smtp.sender_address must not be empty."
  }

  validation {
    condition     = var.smtp == null || length(var.smtp.host) >= 1
    error_message = "smtp.host must not be empty."
  }

  validation {
    condition     = var.smtp == null || var.smtp.password == null || contains(["var", "vault"], var.smtp.password.type)
    error_message = "smtp.password.type must be 'var' or 'vault'."
  }
}
