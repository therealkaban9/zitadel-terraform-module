# Zitadel Terraform Module — Documentation

Documentation for the yaml-based Terraform module managing [Zitadel](https://zitadel.com) Identity Provider entities with Hashicorp Vault integeration.

---

## Contents

| File | Description |
|---|---|
| [0001-terraform-provider.md](./docs/0001-terraform-provider.md) | Full entity table: implementation status, description, limitations |
| [0002-config.md](./docs/0002-config.md) | Complete config.yaml specification with all keywords |
| [0003-terraform-setup.md](./docs/0003-terraform-setup.md) | Module structure, variables, Vault integration |
| [0004-integration.md](./docs/0004-integration.md) | Vault integration in GitLab CI, connecting to Zitadel API |
| [0005-dev-stand.md](./docs/0005-dev-stand.md) | Local dev stand: docker compose + terragrunt |

---

## Links

- [terraform-provider-zitadel](https://registry.terraform.io/providers/zitadel/zitadel/latest)
- [Zitadel Documentation](https://zitadel.com/docs)
- [HashiCorp Vault Provider](https://registry.terraform.io/providers/hashicorp/vault/latest)
- [module/README.md](../module/README.md) — module technical documentation
