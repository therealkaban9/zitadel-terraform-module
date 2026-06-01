# ---------------------------------------------------------------------------
# Message Texts (custom email notification texts)
# ---------------------------------------------------------------------------
# All resources are created only if the corresponding section is set in var.message_texts.
# Note: invite_user is not available at the org level — instance-level only.
#
# IMPORTANT: three resources below (verify_email_otp, verify_phone, verify_sms_otp) are
# implemented in the provider via terraform-plugin-framework (new SDK), while the other
# six use the legacy helper/schema SDK. In the framework implementation, copyToTerraform
# converts an empty string "" to types.StringNull(). If "" is passed from the config, after
# each Read the state becomes null ≠ "", causing infinite drift. Solution: pass null instead
# of "" for all text fields of these three resources (see `!= "" ? v : null` expressions).
#
# SEQUENTIAL CREATION: Zitadel uses event sourcing with a monotonic sequence in the
# events2 table. Creating multiple message_text resources in parallel causes a race on
# the sequence number (duplicate key events2_pkey). The depends_on chain below ensures
# sequential creation and eliminates this error.
# ---------------------------------------------------------------------------

# Email text for confirming the email address on registration or email change
resource "zitadel_verify_email_message_text" "this" {
  count = var.message_texts != null && var.message_texts.verify_email != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.verify_email.language
  button_text = var.message_texts.verify_email.button_text
  footer_text = var.message_texts.verify_email.footer_text
  greeting    = var.message_texts.verify_email.greeting
  pre_header  = var.message_texts.verify_email.pre_header
  subject     = var.message_texts.verify_email.subject
  text        = var.message_texts.verify_email.text
  title       = var.message_texts.verify_email.title
}

# Email text for password reset ("Forgot password?" link)
resource "zitadel_password_reset_message_text" "this" {
  count = var.message_texts != null && var.message_texts.password_reset != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.password_reset.language
  button_text = var.message_texts.password_reset.button_text
  footer_text = var.message_texts.password_reset.footer_text
  greeting    = var.message_texts.password_reset.greeting
  pre_header  = var.message_texts.password_reset.pre_header
  subject     = var.message_texts.password_reset.subject
  text        = var.message_texts.password_reset.text
  title       = var.message_texts.password_reset.title

  depends_on = [zitadel_verify_email_message_text.this]
}

# Email text notifying the user of a successful password change
resource "zitadel_password_change_message_text" "this" {
  count = var.message_texts != null && var.message_texts.password_change != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.password_change.language
  button_text = var.message_texts.password_change.button_text
  footer_text = var.message_texts.password_change.footer_text
  greeting    = var.message_texts.password_change.greeting
  pre_header  = var.message_texts.password_change.pre_header
  subject     = var.message_texts.password_change.subject
  text        = var.message_texts.password_change.text
  title       = var.message_texts.password_change.title

  depends_on = [zitadel_password_reset_message_text.this]
}

# Account initialization email (initial activation, new user invitation)
resource "zitadel_init_message_text" "this" {
  count = var.message_texts != null && var.message_texts.init != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.init.language
  button_text = var.message_texts.init.button_text
  footer_text = var.message_texts.init.footer_text
  greeting    = var.message_texts.init.greeting
  pre_header  = var.message_texts.init.pre_header
  subject     = var.message_texts.init.subject
  text        = var.message_texts.init.text
  title       = var.message_texts.init.title

  depends_on = [zitadel_password_change_message_text.this]
}

# OTP code for email verification (sent for SECOND_FACTOR_TYPE_OTP_EMAIL)
resource "zitadel_verify_email_otp_message_text" "this" {
  count = var.message_texts != null && var.message_texts.verify_email_otp != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.verify_email_otp.language
  button_text = var.message_texts.verify_email_otp.button_text != "" ? var.message_texts.verify_email_otp.button_text : null
  footer_text = var.message_texts.verify_email_otp.footer_text != "" ? var.message_texts.verify_email_otp.footer_text : null
  greeting    = var.message_texts.verify_email_otp.greeting != "" ? var.message_texts.verify_email_otp.greeting : null
  pre_header  = var.message_texts.verify_email_otp.pre_header != "" ? var.message_texts.verify_email_otp.pre_header : null
  subject     = var.message_texts.verify_email_otp.subject != "" ? var.message_texts.verify_email_otp.subject : null
  text        = var.message_texts.verify_email_otp.text != "" ? var.message_texts.verify_email_otp.text : null
  title       = var.message_texts.verify_email_otp.title != "" ? var.message_texts.verify_email_otp.title : null

  depends_on = [zitadel_init_message_text.this]
}

# SMS/email for phone number verification
resource "zitadel_verify_phone_message_text" "this" {
  count = var.message_texts != null && var.message_texts.verify_phone != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.verify_phone.language
  button_text = var.message_texts.verify_phone.button_text != "" ? var.message_texts.verify_phone.button_text : null
  footer_text = var.message_texts.verify_phone.footer_text != "" ? var.message_texts.verify_phone.footer_text : null
  greeting    = var.message_texts.verify_phone.greeting != "" ? var.message_texts.verify_phone.greeting : null
  pre_header  = var.message_texts.verify_phone.pre_header != "" ? var.message_texts.verify_phone.pre_header : null
  subject     = var.message_texts.verify_phone.subject != "" ? var.message_texts.verify_phone.subject : null
  text        = var.message_texts.verify_phone.text != "" ? var.message_texts.verify_phone.text : null
  title       = var.message_texts.verify_phone.title != "" ? var.message_texts.verify_phone.title : null

  depends_on = [zitadel_verify_email_otp_message_text.this]
}

# OTP code via SMS for phone verification (SECOND_FACTOR_TYPE_OTP_SMS)
resource "zitadel_verify_sms_otp_message_text" "this" {
  count = var.message_texts != null && var.message_texts.verify_sms_otp != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.verify_sms_otp.language
  button_text = var.message_texts.verify_sms_otp.button_text != "" ? var.message_texts.verify_sms_otp.button_text : null
  footer_text = var.message_texts.verify_sms_otp.footer_text != "" ? var.message_texts.verify_sms_otp.footer_text : null
  greeting    = var.message_texts.verify_sms_otp.greeting != "" ? var.message_texts.verify_sms_otp.greeting : null
  pre_header  = var.message_texts.verify_sms_otp.pre_header != "" ? var.message_texts.verify_sms_otp.pre_header : null
  subject     = var.message_texts.verify_sms_otp.subject != "" ? var.message_texts.verify_sms_otp.subject : null
  text        = var.message_texts.verify_sms_otp.text != "" ? var.message_texts.verify_sms_otp.text : null
  title       = var.message_texts.verify_sms_otp.title != "" ? var.message_texts.verify_sms_otp.title : null

  depends_on = [zitadel_verify_phone_message_text.this]
}

# Email for passkey/FIDO2 registration (PASSWORDLESS_TYPE_ALLOWED)
resource "zitadel_passwordless_registration_message_text" "this" {
  count = var.message_texts != null && var.message_texts.passwordless_registration != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.passwordless_registration.language
  button_text = var.message_texts.passwordless_registration.button_text
  footer_text = var.message_texts.passwordless_registration.footer_text
  greeting    = var.message_texts.passwordless_registration.greeting
  pre_header  = var.message_texts.passwordless_registration.pre_header
  subject     = var.message_texts.passwordless_registration.subject
  text        = var.message_texts.passwordless_registration.text
  title       = var.message_texts.passwordless_registration.title

  depends_on = [zitadel_verify_sms_otp_message_text.this]
}

# Notification to the user about their account being linked to an organization via domain claim
resource "zitadel_domain_claimed_message_text" "this" {
  count = var.message_texts != null && var.message_texts.domain_claimed != null ? 1 : 0

  org_id = local.org_id

  language    = var.message_texts.domain_claimed.language
  button_text = var.message_texts.domain_claimed.button_text
  footer_text = var.message_texts.domain_claimed.footer_text
  greeting    = var.message_texts.domain_claimed.greeting
  pre_header  = var.message_texts.domain_claimed.pre_header
  subject     = var.message_texts.domain_claimed.subject
  text        = var.message_texts.domain_claimed.text
  title       = var.message_texts.domain_claimed.title

  depends_on = [zitadel_passwordless_registration_message_text.this]
}
