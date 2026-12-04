output "resource_group_name" {
  description = "Main resource group."
  value       = azurerm_resource_group.main.name
}

output "aks_name" {
  description = "AKS cluster name."
  value       = azurerm_kubernetes_cluster.main.name
}

output "acr_name" {
  description = "Container registry name."
  value       = azurerm_container_registry.main.name
}

output "acr_login_server" {
  description = "Registry login server (image name prefix)."
  value       = azurerm_container_registry.main.login_server
}

output "app_public_ip" {
  description = "Public IP of the application."
  value       = azurerm_public_ip.app.ip_address
}

output "app_fqdn" {
  description = "FQDN of the application."
  value       = azurerm_public_ip.app.fqdn
}
