# ---------------------------------------------------------------------------
# SMTP Email Provider (instance level)
# ---------------------------------------------------------------------------

locals {
  # Path to the password secret in Vault (if type = "vault")
  smtp_vault_path = (
    var.smtp != null &&
    var.smtp.password != null &&
    var.smtp.password.type == "vault"
  ) ? var.smtp.password.vault_path : null

  # Resolved SMTP password
  smtp_password = (
    var.smtp != null && var.smtp.password != null ? (
      var.smtp.password.type == "vault" ? (
        data.vault_generic_secret.smtp_password[0].data[var.smtp.password.vault_value]
      ) : var.smtp.password.value
    ) : ""
  )
}

# Read the password from Vault if type = "vault"
data "vault_generic_secret" "smtp_password" {
  count = local.smtp_vault_path != null ? 1 : 0
  path  = local.smtp_vault_path
}

# SMTP provider for sending email notifications (welcome, password reset, etc.)
# Resource is created at the instance level — applies to all organizations.
resource "zitadel_email_provider_smtp" "this" {
  count = var.smtp != null ? 1 : 0

  sender_address   = var.smtp.sender_address
  sender_name      = var.smtp.sender_name
  host             = var.smtp.host
  tls              = var.smtp.tls
  user             = var.smtp.user
  password         = local.smtp_password
  reply_to_address = var.smtp.reply_to_address
  description      = var.smtp.description
  set_active       = var.smtp.set_active
}
