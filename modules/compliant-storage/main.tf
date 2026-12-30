# =============================================================================
# compliant-storage/main.tf
# Creates an Azure Storage Account that follows this project's data-placement
# policy. The policy is a company rule, not a legal requirement: see
# docs/legal-context.md.
#
#   XB-001  location is limited to the approved regions (variables.tf)
#   XB-003  the data_classification tag comes from a required variable
#   XB-004  replication is fixed to LRS, so every copy stays in the region
#   XB-005  cross-tenant replication is off
#
# policies/storage_residency.rego checks the same rules on the Terraform
# plan. XB-002 (personal data only in mexicocentral) is checked there, not
# in this module.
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

resource "azurerm_storage_account" "main" {
  name                     = var.name
  resource_group_name      = var.resource_group_name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # XB-005: objects cannot be replicated to a storage account in another
  # Microsoft Entra tenant.
  cross_tenant_replication_enabled = false

  # Security baseline
  # HTTPS-only traffic is enforced by default in azurerm v4 — no explicit flag needed
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  public_network_access_enabled   = false
  shared_access_key_enabled       = false

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 30
    }
  }

  tags = merge(var.tags, {
    data_classification = var.data_classification
    managed_by          = "terraform"
  })
}