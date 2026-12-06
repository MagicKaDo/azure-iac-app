# AKS control plane: scoped to the node subnet and the app public IP only.
resource "azurerm_role_assignment" "aks_network_subnet" {
  scope                = azurerm_subnet.aks.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "aks_network_pip" {
  scope                = azurerm_public_ip.app.id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.aks.principal_id
  principal_type       = "ServicePrincipal"
}

# Kubelet: pull images from ACR.
resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
  principal_type       = "ServicePrincipal"
}

# Cluster admin via Azure RBAC for Kubernetes.
resource "azurerm_role_assignment" "author_aks_admin" {
  scope                = azurerm_kubernetes_cluster.main.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = var.cluster_admin_object_id
  principal_type       = "User"
}

# App pipeline identity is created by bootstrap/bootstrap-ci.ps1 and outlives the cluster.
data "azurerm_user_assigned_identity" "ci_app" {
  name                = local.names.ci_app_identity
  resource_group_name = local.names.ci_resource_group
}

# App pipeline: push images to ACR.
resource "azurerm_role_assignment" "ci_app_acr_push" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPush"
  principal_id         = data.azurerm_user_assigned_identity.ci_app.principal_id
  principal_type       = "ServicePrincipal"
}

# App pipeline: fetch the cluster kubeconfig (no Kubernetes permissions by itself).
resource "azurerm_role_assignment" "ci_app_aks_user" {
  scope                = azurerm_kubernetes_cluster.main.id
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = data.azurerm_user_assigned_identity.ci_app.principal_id
  principal_type       = "ServicePrincipal"
}

# App pipeline: deploy into the app namespace only.
resource "azurerm_role_assignment" "ci_app_namespace_writer" {
  scope                = azapi_resource.app_namespace.id
  role_definition_name = "Azure Kubernetes Service RBAC Writer"
  principal_id         = data.azurerm_user_assigned_identity.ci_app.principal_id
  principal_type       = "ServicePrincipal"
}
