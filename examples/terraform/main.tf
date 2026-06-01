# Example of using the zitadel module directly via Terraform.
# Reproduces the business configuration from docs/config.yaml:
#   Organization "Example Organization" with two projects, machine users, actions, and flows.
#
# Usage:
#   export ZITADEL_TOKEN="<service-account-token>"
#   terraform init && terraform apply

terraform {
  required_providers {
    zitadel = {
      source  = "zitadel/zitadel"
      version = ">= 2.0"
    }
    vault = {
      source  = "hashicorp/vault"
      version = ">= 3.0"
    }
  }
  required_version = ">= 1.5.7"
}

provider "zitadel" {
  # Zitadel instance domain (without https://)
  domain = "zitadel.example.com"
  # Port (443 for prod, 8080 for local stand)
  port     = "443"
  insecure = false
  # Token is passed via the ZITADEL_TOKEN environment variable
}

provider "vault" {
  address = "https://vault.example.com"
  # Token is passed via the VAULT_TOKEN environment variable
}

module "zitadel" {
  source = "../../module"

  # org_name creates the organization. Mutually exclusive with org_id.
  org_name = "Example Organization"
  # org_id = "123456789012345678"  # alternative: use an existing org
  vault_base_path = "myenv/zitadel/internal-users"

  # -----------------------------------------------------------------------
  # Projects
  # -----------------------------------------------------------------------
  projects = {
    "PlatformA Partners" = {
      has_project_check      = true
      project_role_assertion = true
      roles = [
        # Keys for Service A integration
        { key = "api/service-a/manage", display_name = "api/service-a/manage", group = "api" },
        # Keys for Service B integration
        { key = "api/service-b/manage", display_name = "api/service-b/manage", group = "api" },
        # Product Information Management
        { key = "pim/manage", display_name = "pim/manage" },
        # Logistics Information System
        { key = "lis/manage", display_name = "lis/manage" },
      ]
    }

    "B2B Portal" = {
      has_project_check = true
      roles = [
        { key = "portal/read", display_name = "Portal Read Access" },
        { key = "portal/admin", display_name = "Portal Admin Access" },
      ]
    }
  }

  # -----------------------------------------------------------------------
  # Project Grants (cross-org federation)
  # Delegates the "PlatformA Partners" project to a partner organization.
  # Key for user_grant: "<project_name>/<granted_org_id>"
  # -----------------------------------------------------------------------
  project_grants = [
    {
      project_name   = "PlatformA Partners"
      granted_org_id = "222222222222222222"
      role_keys      = ["api/service-a/manage", "api/service-b/manage", "pim/manage"]
    },
  ]

  # -----------------------------------------------------------------------
  # Machine Users (service accounts)
  # -----------------------------------------------------------------------
  machine_users = {
    # Service A account — needs access to both integrations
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

    # B2B service with minimal permissions — read-only portal access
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

  # -----------------------------------------------------------------------
  # Actions (JS scripts for token enrichment)
  # -----------------------------------------------------------------------
  actions = {
    # Enrich token with data from the external IdP on external authentication
    "enrichUserFromExternalIdp" = {
      script          = <<-JS
        let logger = require("zitadel/log")

        function enrichUserFromExternalIdp(ctx, api) {
          // Process only users from a specific IdP (provider ID is fixed per environment)
          if (ctx.v1.externalUser.externalIdpId != "123456789012345679") {
            return
          }
          logger.log('EXTERNAL_IDP ProviderInfo: ' + JSON.stringify(ctx.v1.providerInfo))
        }
      JS
      timeout         = "10s"
      allowed_to_fail = true
    }
  }

  # -----------------------------------------------------------------------
  # Flows (binding actions to events)
  # -----------------------------------------------------------------------
  flows = [
    # External authentication via IdP (OIDC)
    {
      flow_type    = "FLOW_TYPE_EXTERNAL_AUTHENTICATION"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    # Internal authentication (username/password)
    {
      flow_type    = "FLOW_TYPE_INTERNAL_AUTHENTICATION"
      trigger_type = "TRIGGER_TYPE_PRE_CREATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    # JWT token enrichment (adding claims from external IdP)
    {
      flow_type    = "FLOW_TYPE_CUSTOMISE_TOKEN"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
    # SAML response enrichment
    {
      flow_type    = "FLOW_TYPE_SAML_RESPONSE"
      trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
      action_names = ["enrichUserFromExternalIdp"]
    },
  ]

  # -----------------------------------------------------------------------
  # Org Members
  # -----------------------------------------------------------------------
  org_members = [
    {
      # Machine user ID for "internal-zitadel-custom-ui" — obtained via data source or hardcoded
      user_id = "123456789012345680"
      roles = [
        "ORG_OWNER",
        "ORG_USER_MANAGER",
        "ORG_PROJECT_PERMISSION_EDITOR",
        "ORG_SETTINGS_MANAGER",
        "ORG_USER_PERMISSION_EDITOR",
        "ORG_PROJECT_CREATOR",
        "ORG_ADMIN_IMPERSONATOR",
        "ORG_END_USER_IMPERSONATOR",
        "ORG_USER_SELF_MANAGER",
      ]
    }
  ]

  # -----------------------------------------------------------------------
  # IAM Members (instance-level permissions)
  # -----------------------------------------------------------------------
  iam_members = [
    {
      user_id = "123456789012345680"
      roles = [
        "IAM_OWNER",
        "IAM_ORG_MANAGER",
        "IAM_USER_MANAGER",
        "IAM_LOGIN_CLIENT",
      ]
    }
  ]

  # -----------------------------------------------------------------------
  # Login Policy
  # -----------------------------------------------------------------------
  login_policy = {
    allow_username_password = true
    allow_register          = true
    allow_external_idp      = true
    force_mfa               = false
    force_mfa_local_only    = false
    passwordless_type       = "PASSWORDLESS_TYPE_ALLOWED"
    hide_password_reset     = false
    multi_factors           = ["MULTI_FACTOR_TYPE_U2F_WITH_VERIFICATION"]
    second_factors          = ["SECOND_FACTOR_TYPE_OTP", "SECOND_FACTOR_TYPE_U2F"]
    allowed_idps            = []
  }

  # -----------------------------------------------------------------------
  # Password Complexity
  # -----------------------------------------------------------------------
  password_complexity = {
    min_length    = 12
    has_uppercase = true
    has_lowercase = true
    has_number    = true
    has_symbol    = true
  }

  # -----------------------------------------------------------------------
  # Message Texts (Russian locale example)
  # -----------------------------------------------------------------------
  message_texts = {
    verify_email = {
      language    = "ru"
      button_text = "Подтвердить Email"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Подтверждение email"
      subject     = "Подтвердите ваш email"
      text        = "Нажмите кнопку для подтверждения email"
      title       = "Подтверждение Email"
    }
    password_reset = {
      language    = "ru"
      button_text = "Сбросить пароль"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Запрос на сброс пароля"
      subject     = "Сброс пароля"
      text        = "Нажмите кнопку для сброса пароля"
      title       = "Сброс пароля"
    }
    password_change = {
      language    = "ru"
      button_text = "Подтвердить"
      footer_text = "Example Company"
      greeting    = "Здравствуйте"
      pre_header  = "Изменение пароля"
      subject     = "Ваш пароль изменён"
      text        = "Пароль вашего аккаунта был успешно изменён"
      title       = "Изменение пароля"
    }
  }
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "project_ids" {
  description = "IDs of created projects"
  value       = module.zitadel.project_ids
}

output "machine_user_ids" {
  description = "IDs of created machine users"
  value       = module.zitadel.machine_user_ids
}

output "vault_secret_paths" {
  description = "Vault paths with client secrets"
  value       = module.zitadel.vault_secret_paths
}

output "project_grant_ids" {
  description = "IDs of project grants (<project>/<granted_org_id> → grant_id)"
  value       = module.zitadel.project_grant_ids
}
