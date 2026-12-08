data "azurerm_client_config" "current" {}

# User-assigned so its role assignments exist before the cluster is created.
resource "azurerm_user_assigned_identity" "aks" {
  name                = local.names.aks_identity
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

resource "azurerm_kubernetes_cluster" "main" {
  name                = local.names.aks
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = local.names.aks
  node_resource_group = local.names.node_resource_group
  kubernetes_version  = var.kubernetes_version
  sku_tier            = "Free"
  tags                = local.tags

  # Upgrades are done manually (regional vCPU quota leaves no room for surge nodes).
  node_os_upgrade_channel = "Unmanaged"

  # Entra ID auth with Azure RBAC only; no local admin credentials.
  local_account_disabled = true
  azure_active_directory_role_based_access_control {
    azure_rbac_enabled = true
    tenant_id          = data.azurerm_client_config.current.tenant_id
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.aks.id]
  }

  # Node pools are managed here, not by node auto-provisioning.
  node_provisioning_profile {
    mode = "Manual"
  }

  # Single system pool that also runs application workloads.
  default_node_pool {
    name                         = "system"
    vm_size                      = var.node_vm_size
    node_count                   = var.node_count
    orchestrator_version         = var.kubernetes_version
    max_pods                     = 50
    vnet_subnet_id               = azurerm_subnet.aks.id
    only_critical_addons_enabled = false

    # Same as the Azure default; set explicitly to avoid a perpetual diff.
    upgrade_settings {
      max_surge = "10%"
    }
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    pod_cidr            = local.network.pod_cidr
    service_cidr        = local.network.service_cidr
    dns_service_ip      = local.network.dns_service_ip
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"
  }

  # The cluster needs these permissions at creation time, but does not reference them.
  depends_on = [
    azurerm_role_assignment.aks_network_subnet,
    azurerm_role_assignment.aks_network_pip,
  ]
}

# Created through the Azure API, so the infra pipeline needs no access to the Kubernetes API.
resource "azapi_resource" "app_namespace" {
  type      = "Microsoft.ContainerService/managedClusters/managedNamespaces@2025-09-01"
  name      = local.names.app_namespace
  parent_id = azurerm_kubernetes_cluster.main.id
  location  = azurerm_resource_group.main.location
  tags      = local.tags

  body = {
    properties = {
      labels = {
        "app.kubernetes.io/part-of" = local.project
        # Reject privileged pods; RBAC Writer alone would allow them.
        "pod-security.kubernetes.io/enforce" = "restricted"
      }
      # Fail instead of taking over a namespace created outside Terraform.
      adoptionPolicy = "Never"
      deletePolicy   = "Delete"
      # The service default limits ingress to the same namespace; keep traffic open,
      # the cluster has no network policy engine.
      defaultNetworkPolicy = {
        ingress = "AllowAll"
        egress  = "AllowAll"
      }
      # Required by the service. Sized for a rollout of both Deployments at once, including
      # terminating pods (up to 4 pods each);
      # every pod in the namespace must declare CPU and memory requests and limits.
      defaultResourceQuota = {
        cpuRequest    = "1000m"
        cpuLimit      = "3500m"
        memoryRequest = "1Gi"
        memoryLimit   = "2Gi"
      }
    }
  }
}
