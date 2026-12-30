# =============================================================================
# compliant-keyvault/main.tf
# Creates an Azure Key Vault that follows this project's data-placement
# policy. The policy is a company rule, not a legal requirement: see
# docs/legal-context.md.
#
#   XB-001  location is limited to the approved regions (variables.tf)
#   XB-003  the data_classification tag comes from a required variable
#
# The vault holds the keys and secrets that give access to data, so it is
# classified like the data it protects. Purge protection and the network
# settings below are security settings. They do not decide where keys are
# kept; the location does.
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

data "azurerm_client_config" "current" {}

resource "azurerm_key_vault" "main" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  public_network_access_enabled = false

  # Purge protection: a deleted vault, key or secret stays recoverable until
  # the retention period ends and cannot be purged before that.
  purge_protection_enabled   = true
  soft_delete_retention_days = var.soft_delete_retention_days

  # Disable public network access — Key Vault accessible via private
  # endpoints only in production. For this reference implementation,
  # we restrict to Azure services only.
  enabled_for_disk_encryption     = false
  enabled_for_deployment          = false
  enabled_for_template_deployment = false

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
  }

  tags = merge(var.tags, {
    data_classification = var.data_classification
    managed_by          = "terraform"
  })
}