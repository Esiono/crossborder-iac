# =============================================================================
# policies/storage_residency.rego
# OPA policy that keeps Azure resources, and personal data in particular, in
# the approved regions.
#
# These rules are a company data-placement policy. They are not a legal
# requirement: Mexico's data protection law (LFPDPPP) has no rule that data
# must stay in Mexico and does not prohibit replication or VNet peering.
# docs/legal-context.md explains what the law says and why a company might
# still adopt rules like these.
#
#   XB-001  Resources are created only in the approved regions.
#   XB-002  Data classified as personal is kept only in mexicocentral.
#   XB-003  Resources that hold data carry the data_classification tag.
#   XB-004  Storage replication keeps every copy in the account's region.
#   XB-005  Storage cross-tenant replication is off.
#   XB-006  VNet peering is denied.
#   XB-007  Only reviewed resource types are allowed.
#   XB-008  The input must be a Terraform plan.
#
# Every violation message starts with the ID of its rule.
#
# These rules evaluate Terraform plan JSON output via Conftest in CI.
# A violation fails the CI check on the pull request, before any terraform
# apply runs.
#
# The rules fail closed: a value that is missing from the plan, or that
# Terraform will only know after apply, is denied, because the gate cannot
# check it. A resource type the policy does not know is denied as well.
# =============================================================================

package crossborder.storage

import rego.v1

# =============================================================================
# SETTINGS
# =============================================================================

# Regions where resources may be created.
allowed_regions := {"mexicocentral", "eastus2"}

# The only region where data classified as personal may be kept.
personal_data_region := "mexicocentral"

# Replication types that keep every copy inside the account's own region.
# LRS keeps three copies in one datacenter. ZRS keeps three copies in
# different availability zones of the same region. GRS, RAGRS, GZRS and
# RAGZRS add copies in a second region, so they are not allowed.
allowed_replication_types := {"LRS", "ZRS"}

# Tag that states what kind of data a resource holds, and its allowed values.
classification_tag := "data_classification"

allowed_classifications := {"personal", "non-personal"}

# -----------------------------------------------------------------------------
# Reviewed resource types
# A plan may only contain resource types listed here. For each type someone
# has decided whether it holds data and whether it has a location. Any other
# type is denied until it is added to one of the three sets.
# -----------------------------------------------------------------------------

# Types that store or log data. They need a location and the classification
# tag.
#   Storage account: holds the application's data.
#   Key Vault: holds the keys and secrets that give access to that data.
#   Log Analytics workspace: receives the logs of the other two, and those
#     logs contain caller IP addresses, identities and object names.
data_types := {
    "azurerm_storage_account",
    "azurerm_key_vault",
    "azurerm_log_analytics_workspace",
}

# Types that live in a region but hold no data of their own. They need a
# location. The tag is not required: a resource group is a container, and
# Azure does not pass its tags on to the resources inside it; a virtual
# network and a network security group carry or filter traffic.
regional_types := {
    "azurerm_resource_group",
    "azurerm_virtual_network",
    "azurerm_network_security_group",
}

# Types that have no location attribute. They belong to a parent resource
# and exist wherever the parent is.
child_types := {
    "azurerm_subnet",
    "azurerm_subnet_network_security_group_association",
    "azurerm_monitor_diagnostic_setting",
}

reviewed_types := (data_types | regional_types) | child_types

# VNet peering is not a reviewed type. It has a rule of its own below.
peering_type := "azurerm_virtual_network_peering"

# =============================================================================
# HELPER: all_resources
# Real Terraform plans that call modules (module.storage, module.keyvault,
# module.network, etc. — as every environment in this repo does) nest
# resources under root_module.child_modules[_].resources[_], not directly
# under root_module.resources[_]. walk() traverses the full root_module tree
# — root-level resources plus every level of child_modules, however deeply
# nested — and collects every element found under a "resources" key. Every
# rule below reads from this set, so they catch violations regardless
# of whether a resource lives at the root or inside a module.
# =============================================================================
all_resources contains resource if {
    walk(input.planned_values.root_module, [path, value])
    path[count(path) - 1] == "resources"
    resource := value[_]
}

# Resources that Terraform creates or changes. Data sources only read
# existing infrastructure, so the rules skip them.
managed_resources contains resource if {
    some resource in all_resources
    is_object(resource)
    not resource.mode == "data"
}

# -----------------------------------------------------------------------------
# The four functions below always return a value. This matters: if a rule
# used resource.values.location directly and the key were absent, the rule
# would stop without a result and the resource would pass unnoticed.
# A missing attribute or tag comes back as null.
# -----------------------------------------------------------------------------
type_of(resource) := object.get(resource, "type", "<no type>")

label(resource) := object.get(resource, "address", "<no address>")

value_of(resource, key) := object.get(resource.values, key, null) if {
    is_object(resource.values)
} else := null

tag_of(resource, key) := object.get(resource.values.tags, key, null) if {
    is_object(resource.values.tags)
} else := null

# =============================================================================
# XB-008: the input must be a Terraform plan
# Without planned_values there are no resources to check and every other
# rule would pass with nothing to look at.
#
# The check lives in a rule of its own on purpose. Written inline as
# "not is_object(input.planned_values.root_module)", the deny rule does not
# fire when the path is absent (Conftest 0.71.1), so a file that is not a
# plan would pass. tests/fixtures/noncompliant/not_a_plan.json covers it.
# =============================================================================
input_is_plan if is_object(input.planned_values.root_module)

deny contains msg if {
    not input_is_plan
    msg := "XB-008: The input has no planned_values.root_module, so it is not the JSON form of a Terraform plan (terraform show -json). Nothing can be checked."
}

# =============================================================================
# XB-007: only reviewed resource types
# The other rules know how to check the types in reviewed_types and nothing
# else. A database, a replication link or a gateway connection has its own
# ways of placing or moving data that these rules do not read.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    resource_type := type_of(resource)
    not resource_type in reviewed_types
    resource_type != peering_type
    msg := sprintf(
        "XB-007: Resource '%s' has type '%s', which this policy has not been written to check. Decide whether the type holds data and whether it has a location, then add it to data_types, regional_types or child_types.",
        [label(resource), resource_type],
    )
}

# =============================================================================
# XB-001: a resource that lives in a region must state its location
# Terraform leaves a value out of the plan when it is only known after
# apply. The gate cannot check a location it cannot see.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    type_of(resource) in (data_types | regional_types)
    not is_string(value_of(resource, "location"))
    msg := sprintf(
        "XB-001: Resource '%s' has no location in the plan. It is either missing or only known after apply, so the gate cannot check it.",
        [label(resource)],
    )
}

# =============================================================================
# XB-001: location "global" is denied
# A global resource is not pinned to a region, and the plan does not say
# where Azure keeps its data. No type in reviewed_types needs it.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    value_of(resource, "location") == "global"
    msg := sprintf(
        "XB-001: Resource '%s' uses location 'global'. A global resource is not pinned to a region, so this policy cannot say where its data is kept.",
        [label(resource)],
    )
}

# =============================================================================
# XB-001: every resource with a location must be in an approved region
# Applies to every type, reviewed or not.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    location := value_of(resource, "location")
    is_string(location)
    location != "global"
    not location in allowed_regions
    msg := sprintf(
        "XB-001: Resource '%s' is in region '%s'. Approved regions: %s.",
        [label(resource), location, concat(", ", sort(allowed_regions))],
    )
}

# =============================================================================
# XB-004: storage accounts must use a replication type that stays in the region
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    type_of(resource) == "azurerm_storage_account"
    replication := value_of(resource, "account_replication_type")
    is_string(replication)
    not replication in allowed_replication_types
    msg := sprintf(
        "XB-004: Storage account '%s' uses replication type '%s', which keeps a copy of the data in a second region. Allowed types: %s.",
        [label(resource), replication, concat(", ", sort(allowed_replication_types))],
    )
}

deny contains msg if {
    some resource in managed_resources
    type_of(resource) == "azurerm_storage_account"
    not is_string(value_of(resource, "account_replication_type"))
    msg := sprintf(
        "XB-004: Storage account '%s' has no account_replication_type in the plan. It is either missing or only known after apply, so the gate cannot check it.",
        [label(resource)],
    )
}

# =============================================================================
# XB-005: storage accounts must have cross-tenant replication turned off
# Only an explicit false passes. true, null and a missing value are denied.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    type_of(resource) == "azurerm_storage_account"
    setting := value_of(resource, "cross_tenant_replication_enabled")
    setting != false
    msg := sprintf(
        "XB-005: Storage account '%s' has cross_tenant_replication_enabled = %v. It must be false, so that objects cannot be replicated to a storage account in another Microsoft Entra tenant.",
        [label(resource), setting],
    )
}

# =============================================================================
# XB-003: resources that hold data must be classified
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    type_of(resource) in data_types
    classification := tag_of(resource, classification_tag)
    not classification in allowed_classifications
    msg := sprintf(
        "XB-003: Resource '%s' holds data and must carry the tag %s with one of these values: %s. Found: %v. A tag that is missing or only known after apply is denied.",
        [label(resource), classification_tag, concat(", ", sort(allowed_classifications)), classification],
    )
}

# =============================================================================
# XB-002: personal data stays in one region
# Applies to any resource tagged as personal, whatever its type.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    tag_of(resource, classification_tag) == "personal"
    location := value_of(resource, "location")
    is_string(location)
    location != personal_data_region
    msg := sprintf(
        "XB-002: Resource '%s' is tagged %s = personal and is in region '%s'. Personal data may only be kept in %s.",
        [label(resource), classification_tag, location, personal_data_region],
    )
}

# =============================================================================
# XB-006: VNet peering is denied
# A peering lets traffic flow between two virtual networks. The plan gives
# the ID of the remote network but not its region, so this rule cannot tell
# a peering inside one region from a peering between Mexico and the US.
# It denies all of them. This also blocks peerings that would be harmless.
# =============================================================================
deny contains msg if {
    some resource in managed_resources
    type_of(resource) == peering_type
    msg := sprintf(
        "XB-006: VNet peering '%s' is denied. A peering lets traffic flow between two virtual networks, and the plan does not show the region of the remote network, so this policy cannot tell whether the peering crosses a region. All peerings are denied.",
        [label(resource)],
    )
}
