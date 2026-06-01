terraform {
  required_version = ">= 1.5.7"

  required_providers {
    # Official Zitadel provider for managing IAM entities
    zitadel = {
      source  = "zitadel/zitadel"
      version = ">= 2.0"
    }

    # Vault provider for storing machine user client secrets
    vault = {
      source  = "hashicorp/vault"
      version = ">= 3.0"
    }
  }
}
