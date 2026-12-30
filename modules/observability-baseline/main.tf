# =============================================================================
# observability-baseline/main.tf
# Creates a Log Analytics workspace and the diagnostic settings that send
# logs to it, following this project's data-placement policy. The policy is
# a company rule, not a legal requirement: see docs/legal-context.md.
#
#   XB-001  location is limited to the approved regions (variables.tf)
#   XB-003  the data_classification tag comes from a required variable
#
# Logs contain caller IP addresses, identities and object names, so the
# workspace is classified like the data it describes.
#
# The module receives the monitored resources as IDs (diagnostic_targets)
# and does not check which region they are in. Each environment in this
# repo passes only its own resources.
# =============================================================================

terraform {
  required_version = ">= 1.5"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = var.workspace_name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "PerGB2018"
  retention_in_days   = var.retention_in_days

  tags = merge(var.tags, {
    data_classification = var.data_classification
    managed_by          = "terraform"
  })
}

resource "azurerm_monitor_diagnostic_setting" "main" {
  for_each = var.diagnostic_targets

  name                       = "diag-${each.key}-to-${var.workspace_name}"
  target_resource_id         = each.value
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category_group = "allLogs"
  }

  enabled_metric {
    category = "AllMetrics"
  }
}