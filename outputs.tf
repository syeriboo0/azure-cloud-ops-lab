output "vm_public_ip" {
  value = azurerm_public_ip.pip.ip_address
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/labvm ${var.admin_username}@${azurerm_public_ip.pip.ip_address}"
}

output "storage_account_name" {
  value = azurerm_storage_account.st.name
}
