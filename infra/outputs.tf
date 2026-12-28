output "vm_name" {
  description = "FoundDesk VM name"
  value       = azurerm_linux_virtual_machine.main.name
}

output "vm_public_ip" {
  description = "FoundDesk VM public IP"
  value       = azurerm_public_ip.main.ip_address
}

output "resource_group_name" {
  description = "Assigned resource group"
  value       = data.azurerm_resource_group.team.name
}

output "vm_id" {
  description = "Azure VM resource ID"
  value       = azurerm_linux_virtual_machine.main.id
}