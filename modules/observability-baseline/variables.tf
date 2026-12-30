variable "location" {
  description = "Azure region where the Log Analytics Workspace will be created."
  type        = string

  validation {
    condition     = contains(["mexicocentral", "eastus2"], var.location)
    error_message = "location must be mexicocentral or eastus2, the regions approved by this project's data-placement policy (XB-001)."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group to deploy the workspace into."
  type        = string
}

variable "workspace_name" {
  description = "Name of the Log Analytics Workspace."
  type        = string
}

variable "retention_in_days" {
  description = "Number of days to retain logs. Minimum 30, maximum 730."
  type        = number
  default     = 90

  validation {
    condition     = var.retention_in_days >= 30 && var.retention_in_days <= 730
    error_message = "Log retention must be between 30 and 730 days."
  }
}

variable "diagnostic_targets" {
  description = "Map of resource IDs to send diagnostic logs to this workspace."
  type        = map(string)
  default     = {}
}

variable "data_classification" {
  description = "Kind of data described by the logs this workspace will receive: \"personal\" or \"non-personal\". Written to the data_classification tag, which the OPA policy reads."
  type        = string

  validation {
    condition     = contains(["personal", "non-personal"], var.data_classification)
    error_message = "data_classification must be \"personal\" or \"non-personal\"."
  }
}

variable "tags" {
  description = "Tags to apply to the workspace."
  type        = map(string)
  default     = {}
}
