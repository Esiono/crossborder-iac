# =============================================================================
# environments/us-east2/main.tf
# East US 2 environment for US-side workloads. Data resources here are
# classified non-personal: this project's data-placement policy keeps data
# classified as personal in mexicocentral only (XB-002). The policy is a
# company rule, not a legal requirement: see docs/legal-context.md.
# =============================================================================

resource "azurerm_resource_group" "main" {
  name     = "rg-crossborder-us-east2"
  location = "eastus2"

  tags = {
    environment         = "us-east2"
    managed_by          = "terraform"
    data_classification = "non-personal"
  }
}

module "storage" {
  source = "../../modules/compliant-storage"

  name                = "stcrossborderus001"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  data_classification = "non-personal"

  tags = {
    environment = "us-east2"
    purpose     = "application-data"
  }
}

module "keyvault" {
  source = "../../modules/compliant-keyvault"

  name                = "kv-crossborder-us-001"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  data_classification = "non-personal"

  tags = {
    environment = "us-east2"
    purpose     = "encryption-keys"
  }
}

module "network" {
  source = "../../modules/compliant-network"

  name                = "vnet-crossborder-us-east2"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.1.0.0/16"]

  subnets = {
    "snet-app" = {
      address_prefixes = ["10.1.1.0/24"]
    }
    "snet-data" = {
      address_prefixes = ["10.1.2.0/24"]
    }
  }

  tags = {
    environment = "us-east2"
    purpose     = "application-network"
  }
}

module "observability" {
  source = "../../modules/observability-baseline"

  workspace_name      = "law-crossborder-us-east2"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  data_classification = "non-personal"
  retention_in_days   = 90

  diagnostic_targets = {
    "storage"  = module.storage.id
    "keyvault" = module.keyvault.id
    "vnet"     = module.network.vnet_id
  }

  tags = {
    environment = "us-east2"
    purpose     = "compliance-logging"
  }
}