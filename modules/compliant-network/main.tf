# =============================================================================
# compliant-network/main.tf
# Creates a virtual network, its subnets and one network security group per
# subnet, following this project's data-placement policy. The policy is a
# company rule, not a legal requirement: see docs/legal-context.md.
#
#   XB-001  location is limited to the approved regions (variables.tf)
#   XB-006  this module creates no VNet peering, and
#           policies/storage_residency.rego denies a peering in any plan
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

resource "azurerm_virtual_network" "main" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space

  tags = merge(var.tags, {
    managed_by = "terraform"
  })
}

resource "azurerm_subnet" "main" {
  for_each = var.subnets

  name                 = each.key
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = each.value.address_prefixes
}

# Default-deny baseline. This reference implementation provides explicit
# deny-all as the secure default; real deployments should add specific
# allow rules scoped to actual application traffic needs.
resource "azurerm_network_security_group" "main" {
  for_each            = var.subnets
  name                = "nsg-${each.key}"
  location            = var.location
  resource_group_name = var.resource_group_name

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  tags = merge(var.tags, {
    managed_by = "terraform"
  })
}

resource "azurerm_subnet_network_security_group_association" "main" {
  for_each                  = var.subnets
  subnet_id                 = azurerm_subnet.main[each.key].id
  network_security_group_id = azurerm_network_security_group.main[each.key].id
}