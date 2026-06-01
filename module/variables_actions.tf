# ---------------------------------------------------------------------------
# Actions (JS scripts) and Flows (event bindings)
# ---------------------------------------------------------------------------

variable "actions" {
  description = <<-EOT
    Map of actions (JavaScript scripts) for handling Zitadel events.
    Map key — action name (MUST match the function name in the script).

    Example:
      actions = {
        "enrichUserFromExternalIdp" = {
          script          = file("scripts/enrichUserFromExternalIdp.js")
          timeout         = "10s"
          allowed_to_fail = true
        }
      }
  EOT
  type = map(object({
    # JavaScript action code. The function name in the code must match the map key.
    script = string

    # Maximum execution time. Go duration format: "10s", "1m", "500ms"
    timeout = optional(string, "10s")

    # If true — an action error does not interrupt the authentication process
    allowed_to_fail = optional(bool, false)
  }))
  default = {}

  validation {
    condition = alltrue([
      for name, _ in var.actions : can(regex("^[a-zA-Z][a-zA-Z0-9_]*$", name))
    ])
    error_message = "Action name must be a valid JS identifier (start with a letter, only letters/digits/_)."
  }

  validation {
    condition = alltrue([
      for name, a in var.actions : can(regex("^[0-9]*(\\.[0-9]*)?(ns|us|µs|ms|s|m|h)$", a.timeout))
    ])
    error_message = "timeout must be in Go duration format: '10s', '1m', '500ms'."
  }

  validation {
    condition = alltrue([
      for name, a in var.actions : length(a.script) >= 1
    ])
    error_message = "script must not be empty."
  }
}

variable "flows" {
  description = <<-EOT
    List of flow triggers: binding actions to Zitadel event types.

    Allowed flow_type values:
      FLOW_TYPE_EXTERNAL_AUTHENTICATION  — external authentication (OIDC/SAML IdP)
      FLOW_TYPE_INTERNAL_AUTHENTICATION  — internal authentication (username/password)
      FLOW_TYPE_CUSTOMISE_TOKEN          — JWT/OIDC token enrichment
      FLOW_TYPE_SAML_RESPONSE            — SAML response enrichment

    Allowed trigger_type values:
      TRIGGER_TYPE_POST_AUTHENTICATION         — after successful authentication
      TRIGGER_TYPE_PRE_CREATION                — before user creation
      TRIGGER_TYPE_POST_CREATION               — after user creation
      TRIGGER_TYPE_PRE_SAML_RESPONSE_CREATION  — before generating the SAML response

    Example:
      flows = [
        {
          flow_type    = "FLOW_TYPE_EXTERNAL_AUTHENTICATION"
          trigger_type = "TRIGGER_TYPE_POST_AUTHENTICATION"
          action_names = ["enrichUserFromExternalIdp"]
        }
      ]
  EOT
  type = list(object({
    flow_type    = string
    trigger_type = string
    # Names of actions from var.actions executed when the trigger fires
    action_names = list(string)
  }))
  default = []

  validation {
    condition = alltrue([
      for f in var.flows : contains([
        "FLOW_TYPE_EXTERNAL_AUTHENTICATION",
        "FLOW_TYPE_INTERNAL_AUTHENTICATION",
        "FLOW_TYPE_CUSTOMISE_TOKEN",
        "FLOW_TYPE_SAML_RESPONSE",
      ], f.flow_type)
    ])
    error_message = "flow_type must be one of: FLOW_TYPE_EXTERNAL_AUTHENTICATION, FLOW_TYPE_INTERNAL_AUTHENTICATION, FLOW_TYPE_CUSTOMISE_TOKEN, FLOW_TYPE_SAML_RESPONSE."
  }

  validation {
    condition = alltrue([
      for f in var.flows : contains([
        "TRIGGER_TYPE_POST_AUTHENTICATION",
        "TRIGGER_TYPE_PRE_CREATION",
        "TRIGGER_TYPE_POST_CREATION",
        "TRIGGER_TYPE_PRE_SAML_RESPONSE_CREATION",
      ], f.trigger_type)
    ])
    error_message = "trigger_type must be one of: TRIGGER_TYPE_POST_AUTHENTICATION, TRIGGER_TYPE_PRE_CREATION, TRIGGER_TYPE_POST_CREATION, TRIGGER_TYPE_PRE_SAML_RESPONSE_CREATION."
  }

  validation {
    condition = alltrue([
      for f in var.flows : length(f.action_names) >= 1
    ])
    error_message = "Each flow must reference at least one action (action_names must not be empty)."
  }
}
