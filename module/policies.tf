# ---------------------------------------------------------------------------
# Login Policy + Password Complexity Policy
# ---------------------------------------------------------------------------

# Login Policy — controls login screen behavior for the organization.
# Overrides the default instance settings.
# Created only if var.login_policy != null.
resource "zitadel_login_policy" "this" {
  count = var.login_policy != null ? 1 : 0

  org_id = local.org_id

  user_login               = var.login_policy.user_login
  allow_register           = var.login_policy.allow_register
  allow_external_idp       = var.login_policy.allow_external_idp
  force_mfa                = var.login_policy.force_mfa
  force_mfa_local_only     = var.login_policy.force_mfa_local_only
  passwordless_type        = var.login_policy.passwordless_type
  hide_password_reset      = var.login_policy.hide_password_reset
  allow_domain_discovery   = var.login_policy.allow_domain_discovery
  disable_login_with_email = var.login_policy.disable_login_with_email
  disable_login_with_phone = var.login_policy.disable_login_with_phone
  ignore_unknown_usernames = var.login_policy.ignore_unknown_usernames
  default_redirect_uri     = var.login_policy.default_redirect_uri
  multi_factors            = var.login_policy.multi_factors
  second_factors           = var.login_policy.second_factors
  idps                     = var.login_policy.idps

  # Login Behavior & Security — skip empty strings (inherit from instance)
  password_check_lifetime       = var.login_policy.password_check_lifetime != "" ? var.login_policy.password_check_lifetime : null
  mfa_init_skip_lifetime        = var.login_policy.mfa_init_skip_lifetime != "" ? var.login_policy.mfa_init_skip_lifetime : null
  second_factor_check_lifetime  = var.login_policy.second_factor_check_lifetime != "" ? var.login_policy.second_factor_check_lifetime : null
  multi_factor_check_lifetime   = var.login_policy.multi_factor_check_lifetime != "" ? var.login_policy.multi_factor_check_lifetime : null
  external_login_check_lifetime = var.login_policy.external_login_check_lifetime != "" ? var.login_policy.external_login_check_lifetime : null
}

# Password Complexity Policy — password strength requirements for organization users.
# Overrides the default instance settings.
# Created only if var.password_complexity != null.
resource "zitadel_password_complexity_policy" "this" {
  count = var.password_complexity != null ? 1 : 0

  org_id = local.org_id

  min_length    = var.password_complexity.min_length
  has_uppercase = var.password_complexity.has_uppercase
  has_lowercase = var.password_complexity.has_lowercase
  has_number    = var.password_complexity.has_number
  has_symbol    = var.password_complexity.has_symbol
}
