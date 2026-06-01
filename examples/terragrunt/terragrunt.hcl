# Example of using the zitadel module via Terragrunt.
# Pattern is analogous to terraform-prod/environments/myenv/certificate-manager/terragrunt.hcl.
#
# The environment structure assumes root.hcl with:
#   locals.common_gitlab_settings.git_base_url
#   locals.environments["myenv"].zitadel.org_id
#   locals.environments["myenv"].vault.base_path

locals {
  common       = read_terragrunt_config(find_in_parent_folders("root.hcl"))
  git_base_url = local.common.locals.common_gitlab_settings.git_base_url
  env_config   = local.common.locals.environments["myenv"]
}

include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${local.git_base_url}/zitadel.git//module?ref=0.1.0"
}

inputs = {
  # org_name creates a new organization. Mutually exclusive with org_id.
  # org_name = local.env_config.zitadel.org_name
  org_id          = local.env_config.zitadel.org_id
  vault_base_path = "${local.env_config.vault.base_path}/zitadel/internal-users"

  # -------------------------------------------------------------------------
  # Identity Providers
  # Credentials are read from Vault by the module — not hardcoded in config.
  # Create the secret first: vault kv put myenv/zitadel/idp/external-idp client-id=... client-secret=...
  # After creating the IdP its ID is available via output module.idp_ids.
  # -------------------------------------------------------------------------
  # todo: temporary do not create
  # idps = [
  #   {
  #     name          = "External Identity Provider"
  #     provider_type = "oauth"   # explicit endpoints — token/userinfo on an internal gateway

  #     # Credentials from Vault — the module reads the secret using vault_path/vault_value
  #     client_id = {
  #       type        = "vault"
  #       vault_path  = "${local.env_config.vault.base_path}/zitadel/idp/external-idp"
  #       vault_value = "client-id"
  #     }
  #     client_secret = {
  #       type        = "vault"
  #       vault_path  = "${local.env_config.vault.base_path}/zitadel/idp/external-idp"
  #       vault_value = "client-secret"
  #     }

  #     authorization_endpoint = "https://idp.example-idp.com/oauth/authorize"
  #     token_endpoint         = "https://idp.example-idp.com/oauth/token"
  #     user_endpoint          = "https://idp.example-idp.com/oauth/userinfo"
  #     id_attribute           = "sub"

  #     scopes = ["openid", "profile", "email", "phone"]

  #     use_pkce            = false
  #     auto_linking        = "AUTO_LINKING_OPTION_EMAIL"
  #     is_creation_allowed = true   # create user on first login
  #     is_linking_allowed  = true   # allow linking to existing account
  #     is_auto_creation    = false  # show confirmation screen
  #     is_auto_update      = true   # sync profile on every login
  #   }
  # ]

  # -------------------------------------------------------------------------
  # Project Grants (cross-org federation)
  # Delegates the "PlatformA Partners" project to a partner organization.
  # Key for user_grant: "<project_name>/<granted_org_id>"
  # -------------------------------------------------------------------------
  project_grants = [
    {
      project_name   = "PlatformA Partners"
      granted_org_id = "222222222222222222"
      role_keys      = ["api/service-a/manage", "api/service-b/manage", "pim/manage"]
    },
  ]

  # -------------------------------------------------------------------------
  # Projects
  # -------------------------------------------------------------------------
  projects = {
    "PlatformA Partners" = {
      has_project_check      = true
      project_role_assertion = true
      roles = [
        { key = "api/service-a/manage",  display_name = "api/service-a/manage",  group = "api" },
        { key = "api/service-b/manage",  display_name = "api/service-b/manage",  group = "api" },
        { key = "pim/manage", display_name = "pim/manage" },
        { key = "lis/manage", display_name = "lis/manage" },
      ]
      applications = [
        {
          name             = "partner-portal"
          redirect_uris    = ["https://portal.example.com/auth/callback"]
          post_logout_redirect_uris = ["https://portal.example.com/"]
          response_types   = ["OIDC_RESPONSE_TYPE_CODE"]
          grant_types      = ["OIDC_GRANT_TYPE_AUTHORIZATION_CODE", "OIDC_GRANT_TYPE_REFRESH_TOKEN"]
          app_type         = "OIDC_APP_TYPE_WEB"
          auth_method_type = "OIDC_AUTH_METHOD_TYPE_BASIC"
          dev_mode         = false
        }
      ]
    }

    "B2B Portal" = {
      has_project_check = true
      roles = [
        { key = "portal/read",  display_name = "Portal Read Access" },
        { key = "portal/admin", display_name = "Portal Admin Access" },
      ]
      applications = []
    }
  }

  # -------------------------------------------------------------------------
  # Machine Users
  # -------------------------------------------------------------------------
  machine_users = {
    "internal-service-a" = {
      description       = "Internal service account for Service A"
      access_token_type = "ACCESS_TOKEN_TYPE_BEARER"
      with_secret       = true
      vault             = { enabled = true }
      authorizations = [
        {
          project_name = "PlatformA Partners"
          roles        = ["api/service-b/manage", "api/service-a/manage"]
        }
      ]
    }

    "internal-b2b-service" = {
      description       = "Internal service account for B2B portal"
      access_token_type = "ACCESS_TOKEN_TYPE_BEARER"
      with_secret       = true
      vault             = { enabled = true }
      authorizations = [
        {
          project_name = "B2B Portal"
          roles        = ["portal/read"]
        }
      ]
    }

    # Example: authorization via project grant (cross-org)
    # project_grant_key = "<project_name>/<granted_org_id>"
    # Mutually exclusive with project_name — use only one of the two.
    "internal-partner-a-svc" = {
      description = "Partner Org A service account — accesses project via grant"
      vault       = { enabled = true }
      authorizations = [
        {
          project_grant_key = "PlatformA Partners/222222222222222222"
          roles             = ["pim/manage", "api/service-a/manage"]
        }
      ]
    }
  }

  # -------------------------------------------------------------------------
  # Actions
  # -------------------------------------------------------------------------
  actions = {
    "enrichUserFromExternalIdp" = {
      # Path to script relative to the terragrunt module root
      script          = file("${get_terragrunt_dir()}/scripts/enrichUserFromExternalIdp.js")
      timeout         = "10s"
      allowed_to_fail = true
    }
  }

  # -------------------------------------------------------------------------
  # Flows
  # -------------------------------------------------------------------------
  flows = [
    {
      flow_type    = "FLOW_TYPE_EXTERNAL_AUTHENTICATION"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    {
      flow_type    = "FLOW_TYPE_INTERNAL_AUTHENTICATION"
      trigger_type = "TRIGGER_TYPE_PRE_CREATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    {
      flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    {
      flow_type    = "FLOW_TYPE_SAML_RESPONSE"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
  ]

  # -------------------------------------------------------------------------
  # Managers: Org + IAM Members
  # Using user_name for name-based lookup — not dependent on the environment's numeric ID.
  # The module performs the lookup itself via Zitadel API (data.zitadel_machine_users).
  # -------------------------------------------------------------------------
  org_members = [
    {
      # custom-login-ui — machine user managing the login screen (Custom Login UI)
      user_name = local.env_config.zitadel.custom_ui_user_name
      roles = [
        "ORG_OWNER", "ORG_USER_MANAGER", "ORG_PROJECT_PERMISSION_EDITOR",
        "ORG_SETTINGS_MANAGER", "ORG_USER_PERMISSION_EDITOR",
        "ORG_PROJECT_CREATOR", "ORG_ADMIN_IMPERSONATOR",
        "ORG_END_USER_IMPERSONATOR", "ORG_USER_SELF_MANAGER",
      ]
    }
  ]

  iam_members = [
    {
      user_name = local.env_config.zitadel.custom_ui_user_name
      roles     = ["IAM_OWNER", "IAM_ORG_MANAGER", "IAM_USER_MANAGER", "IAM_LOGIN_CLIENT"]
    }
  ]

  # -------------------------------------------------------------------------
  # Security policies
  # -------------------------------------------------------------------------
  login_policy = {
    user_login        = true
    force_mfa         = false
    passwordless_type = "PASSWORDLESS_TYPE_ALLOWED"
    multi_factors     = ["MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION"]
    second_factors    = ["SECOND_FACTOR_TYPE_OTP", "SECOND_FACTOR_TYPE_U2F"]

    # Login Behavior & Security
    password_check_lifetime       = "240h"
    mfa_init_skip_lifetime        = "720h"
    second_factor_check_lifetime  = "18h"
    multi_factor_check_lifetime   = "12h"
    external_login_check_lifetime = "240h"
  }

  password_complexity = {
    min_length    = 12
    has_uppercase = true
    has_lowercase = true
    has_number    = true
    has_symbol    = true
  }

  # -------------------------------------------------------------------------
  # Message Texts
  # -------------------------------------------------------------------------
  message_texts = {
    verify_email = {
      language    = "ru"
      button_text = "Подтвердить Email"
      subject     = "Подтвердите ваш email"
      text        = "Нажмите кнопку для подтверждения email"
      title       = "Подтверждение Email"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Подтверждение email"
    }
    password_reset = {
      language    = "ru"
      button_text = "Сбросить пароль"
      subject     = "Сброс пароля"
      text        = "Нажмите кнопку для сброса пароля"
      title       = "Сброс пароля"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Запрос на сброс пароля"
    }
    password_change = {
      language    = "ru"
      button_text = "Подтвердить"
      subject     = "Ваш пароль изменён"
      text        = "Пароль вашего аккаунта был успешно изменён"
      title       = "Изменение пароля"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Изменение пароля"
    }
  }
}
