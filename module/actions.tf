# ---------------------------------------------------------------------------
# Actions + Trigger Actions (Flows)
# ---------------------------------------------------------------------------

# Actions — JavaScript scripts executed in the Zitadel runtime.
# The action name MUST match the function name in the script (validated server-side by Zitadel).
resource "zitadel_action" "this" {
  for_each = var.actions

  org_id = local.org_id

  # Action name = map key = JS function name in the script
  name   = each.key
  script = each.value.script

  # Execution timeout in Go duration format: "10s", "1m"
  timeout = each.value.timeout

  # If true — an error in the action does not interrupt the authentication flow
  allowed_to_fail = each.value.allowed_to_fail
}

# ---------------------------------------------------------------------------
# Trigger Actions (binding actions to a flow + trigger)
# ---------------------------------------------------------------------------

# Resource key: "<flow_type>/<trigger_type>" — unique pair for each trigger.
# One trigger_actions object groups all actions for a given flow+trigger pair.
resource "zitadel_trigger_actions" "this" {
  for_each = {
    for f in var.flows : "${f.flow_type}/${f.trigger_type}" => f
  }

  org_id = local.org_id

  flow_type    = each.value.flow_type
  trigger_type = each.value.trigger_type

  # Resolve action IDs by name from zitadel_action.this
  action_ids = [
    for name in each.value.action_names : zitadel_action.this[name].id
  ]
}
