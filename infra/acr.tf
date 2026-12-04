resource "azurerm_container_registry" "main" {
  name                = local.names.acr
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "Basic"
  tags                = local.tags

  admin_enabled = false

  # GitHub-hosted runners push from outside the VNet.
  public_network_access_enabled = true

  # Required for the built-in AcrPull/AcrPush roles (ABAC mode uses different ones).
  role_assignment_mode = "LegacyRegistryPermissions"
}
