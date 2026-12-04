
resource "azurerm_virtual_network" "main" {
  name                = local.names.vnet
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = [local.network.vnet_cidr]
  tags                = local.tags
}

resource "azurerm_subnet" "aks" {
  name                 = local.names.subnet_aks
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = [local.network.subnet_aks_cidr]

  # No default outbound access; egress goes through the cluster load balancer.
  default_outbound_access_enabled = false
}

# Static app IP, attached to the frontend Service via annotations.
resource "azurerm_public_ip" "app" {
  name                = local.names.public_ip
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "Standard"
  allocation_method   = "Static"
  domain_name_label   = local.names.dns_label
  tags                = local.tags
}

# Default rules (LB probes, DenyAllInBound) still apply.
resource "azurerm_network_security_group" "aks" {
  name                = local.names.nsg_aks
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags

  security_rule {
    name                       = "allow-internet-http-to-app"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "Internet"
    source_port_range          = "*"
    destination_address_prefix = azurerm_public_ip.app.ip_address
    destination_port_range     = "80"
  }

  # Intra-cluster traffic required by Azure CNI Overlay.
  security_rule {
    name                       = "allow-nodes-to-nodes"
    priority                   = 200
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = local.network.subnet_aks_cidr
    source_port_range          = "*"
    destination_address_prefix = local.network.subnet_aks_cidr
    destination_port_range     = "*"
  }

  security_rule {
    name                       = "allow-nodes-to-pods"
    priority                   = 210
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = local.network.subnet_aks_cidr
    source_port_range          = "*"
    destination_address_prefix = local.network.pod_cidr
    destination_port_range     = "*"
  }

  security_rule {
    name                       = "allow-pods-to-pods"
    priority                   = 220
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_address_prefix      = local.network.pod_cidr
    source_port_range          = "*"
    destination_address_prefix = local.network.pod_cidr
    destination_port_range     = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "aks" {
  subnet_id                 = azurerm_subnet.aks.id
  network_security_group_id = azurerm_network_security_group.aks.id
}
