# ---------------------------------------------------------------------------
# Security policies and notification texts
# ---------------------------------------------------------------------------

variable "login_policy" {
  description = <<-EOT
    Login policy settings for the organization.
    Overrides the default instance settings.
    If null — the org inherits the instance policy.

    Example:
      login_policy = {
        user_login        = true
        force_mfa         = false
        passwordless_type = "PASSWORDLESS_TYPE_ALLOWED"
        multi_factors     = ["MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION"]
        second_factors    = ["SECOND_FACTOR_TYPE_OTP", "SECOND_FACTOR_TYPE_U2F"]

        # Session lifetimes (Go duration: "240h", "8h", "0s" = always check)
        password_check_lifetime        = "240h"
        mfa_init_skip_lifetime         = "720h"
        second_factor_check_lifetime   = "18h"
        multi_factor_check_lifetime    = "12h"
        external_login_check_lifetime  = "240h"
      }
  EOT
  type = object({
    # Allow login with username/password (Zitadel attr: user_login)
    user_login         = optional(bool, true)
    allow_register     = optional(bool, true)
    allow_external_idp = optional(bool, true)
    force_mfa          = optional(bool, false)
    # Force MFA only for local authentication (not for IdP)
    force_mfa_local_only = optional(bool, false)
    # PASSWORDLESS_TYPE_NOT_ALLOWED or PASSWORDLESS_TYPE_ALLOWED
    passwordless_type        = optional(string, "PASSWORDLESS_TYPE_ALLOWED")
    hide_password_reset      = optional(bool, false)
    allow_domain_discovery   = optional(bool, false)
    disable_login_with_email = optional(bool, false)
    disable_login_with_phone = optional(bool, false)
    ignore_unknown_usernames = optional(bool, false)
    default_redirect_uri     = optional(string, "")
    multi_factors            = optional(list(string), ["MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION"])
    second_factors           = optional(list(string), ["SECOND_FACTOR_TYPE_OTP", "SECOND_FACTOR_TYPE_U2F"])
    # IDs of external IdPs allowed for login (Zitadel attr: idps)
    idps = optional(list(string), [])

    # ---------------------------------------------------------------------------
    # Login Behavior & Security (check lifetimes, Go duration strings)
    # "0s" = check on every login; "" = use the instance value
    # ---------------------------------------------------------------------------
    # How long a password check remains valid
    password_check_lifetime = optional(string, "")
    # How long to defer the MFA setup requirement (after first login)
    mfa_init_skip_lifetime = optional(string, "")
    # How long a 2FA check remains valid (TOTP, U2F)
    second_factor_check_lifetime = optional(string, "")
    # How long an MFA check remains valid (U2F with verification)
    multi_factor_check_lifetime = optional(string, "")
    # How long an external authentication session remains valid (IdP session)
    external_login_check_lifetime = optional(string, "")
  })
  default = null

  validation {
    condition = var.login_policy == null || contains(
      ["PASSWORDLESS_TYPE_NOT_ALLOWED", "PASSWORDLESS_TYPE_ALLOWED"],
      var.login_policy.passwordless_type
    )
    error_message = "passwordless_type must be PASSWORDLESS_TYPE_NOT_ALLOWED or PASSWORDLESS_TYPE_ALLOWED."
  }

  validation {
    condition = var.login_policy == null || alltrue([
      for mf in var.login_policy.multi_factors :
      contains(["MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION"], mf)
    ])
    error_message = "multi_factors supports: MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION."
  }

  validation {
    condition = var.login_policy == null || alltrue([
      for sf in var.login_policy.second_factors :
      contains([
        "SECOND_FACTOR_TYPE_OTP", "SECOND_FACTOR_TYPE_U2F",
        "SECOND_FACTOR_TYPE_OTP_EMAIL", "SECOND_FACTOR_TYPE_OTP_SMS"
      ], sf)
    ])
    error_message = "second_factors supports: SECOND_FACTOR_TYPE_OTP, SECOND_FACTOR_TYPE_U2F, SECOND_FACTOR_TYPE_OTP_EMAIL, SECOND_FACTOR_TYPE_OTP_SMS."
  }
}

variable "password_complexity" {
  description = <<-EOT
    Password complexity settings for the organization.
    If null — the org inherits the instance policy.

    Example:
      password_complexity = {
        min_length    = 12
        has_uppercase = true
        has_lowercase = true
        has_number    = true
        has_symbol    = true
      }
  EOT
  type = object({
    # Minimum password length (recommended >= 8)
    min_length    = optional(number, 8)
    has_uppercase = optional(bool, true)
    has_lowercase = optional(bool, true)
    has_number    = optional(bool, true)
    # Special characters: $, #, !, @, etc.
    has_symbol = optional(bool, true)
  })
  default = null

  validation {
    condition     = var.password_complexity == null || (var.password_complexity.min_length >= 1 && var.password_complexity.min_length <= 72)
    error_message = "min_length must be between 1 and 72 (bcrypt limitation)."
  }
}

variable "message_texts" {
  description = <<-EOT
    Custom email notification texts at the organization level.
    Supported types: verify_email, password_reset, password_change,
    init, verify_email_otp, verify_phone, verify_sms_otp,
    passwordless_registration, domain_claimed.

    Note: invite_user is only available at the instance level (org-level is not supported).

    Example:
      message_texts = {
        verify_email = {
          language    = "en"
          button_text = "Verify Email"
          subject     = "Please verify your email"
          text        = "Click the button to confirm"
          title       = "Email Verification"
        }
        init = {
          language    = "en"
          button_text = "Activate account"
          subject     = "Account activation"
        }
      }
  EOT
  type = object({
    # Email confirmation message sent on registration or email address change
    verify_email = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # Password reset email ("Forgot password?")
    password_reset = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # Notification of a successful password change
    password_change = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # Account initialization email (first login, activation)
    init = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # OTP code for email verification (SECOND_FACTOR_TYPE_OTP_EMAIL)
    verify_email_otp = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # SMS notification for phone number verification
    verify_phone = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # OTP code for phone verification via SMS (SECOND_FACTOR_TYPE_OTP_SMS)
    verify_sms_otp = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # Email for passkey/FIDO2 registration (passwordless flow)
    passwordless_registration = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
    # Notification about a user being linked to an organization via domain claim
    domain_claimed = optional(object({
      language    = optional(string, "en")
      button_text = optional(string, "")
      footer_text = optional(string, "")
      greeting    = optional(string, "")
      pre_header  = optional(string, "")
      subject     = optional(string, "")
      text        = optional(string, "")
      title       = optional(string, "")
    }))
  })
  default = null

  validation {
    condition = var.message_texts == null || var.message_texts.verify_email == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.verify_email.language
    )
    error_message = "message_texts.verify_email.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.password_reset == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.password_reset.language
    )
    error_message = "message_texts.password_reset.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.password_change == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.password_change.language
    )
    error_message = "message_texts.password_change.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.init == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.init.language
    )
    error_message = "message_texts.init.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.verify_email_otp == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.verify_email_otp.language
    )
    error_message = "message_texts.verify_email_otp.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.verify_phone == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.verify_phone.language
    )
    error_message = "message_texts.verify_phone.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.verify_sms_otp == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.verify_sms_otp.language
    )
    error_message = "message_texts.verify_sms_otp.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.passwordless_registration == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.passwordless_registration.language
    )
    error_message = "message_texts.passwordless_registration.language must be an ISO 639-1 language code."
  }

  validation {
    condition = var.message_texts == null || var.message_texts.domain_claimed == null || contains(
      ["en", "ru", "de", "fr", "it", "ja", "ko", "nl", "pl", "pt", "zh"],
      var.message_texts.domain_claimed.language
    )
    error_message = "message_texts.domain_claimed.language must be an ISO 639-1 language code."
  }
}
