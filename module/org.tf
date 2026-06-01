# ---------------------------------------------------------------------------
# Organization
# ---------------------------------------------------------------------------

# Creates the organization if var.org_name is set.
# If var.org_id is set — the organization must already exist; no resource is created.
resource "zitadel_org" "this" {
  count = var.org_name != "" ? 1 : 0
  name  = var.org_name
}

# The actual org_id used by all module resources.
# Source: var.org_id (existing org) or zitadel_org.this[0].id (created org).
locals {
  org_id = var.org_id != "" ? var.org_id : zitadel_org.this[0].id
}

# Validation: exactly one of the two must be set (org_id XOR org_name).
check "org_input_exclusive" {
  assert {
    condition     = var.org_id != "" || var.org_name != ""
    error_message = "Provide org_id (existing org) or org_name (create a new org) — exactly one is required."
  }
  assert {
    condition     = !(var.org_id != "" && var.org_name != "")
    error_message = "org_id and org_name are mutually exclusive — provide only one."
  }
}
