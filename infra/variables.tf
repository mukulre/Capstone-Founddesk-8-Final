variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Existing assigned resource group"
  type        = string
  default     = "RG-Birlasoft24"
}

variable "location" {
  description = "Approved Azure region"
  type        = string
  default     = "centralindia"
}

variable "team_name" {
  description = "Team identifier"
  type        = string
  default     = "t08"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "lab"
}

variable "vm_size" {
  description = "Trainer-approved VM SKU"
  type        = string
  default     = "Standard_B2ls_v2"
}

variable "admin_username" {
  description = "VM administrator username"
  type        = string
  default     = "labadmin"
}

variable "ssh_public_key" {
  description = "Approved SSH public key"
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "Approved SSH source CIDR"
  type        = string
}

variable "vm_identity_id" {
  description = "Existing user-assigned managed identity resource ID"
  type        = string
  default     = "/subscriptions/44d80e79-9051-4a78-b819-ed7e1db15997/resourceGroups/RG-Birlasoft24/providers/Microsoft.ManagedIdentity/userAssignedIdentities/founddesk-t08-vm-muk"
}

variable "vnet_address_space" {
  description = "VNet address space"
  type        = list(string)
  default     = ["10.40.0.0/16"]
}

variable "subnet_address_prefixes" {
  description = "Subnet address prefixes"
  type        = list(string)
  default     = ["10.40.1.0/24"]
}