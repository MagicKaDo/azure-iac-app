# Subscription is taken from ARM_SUBSCRIPTION_ID.
provider "azurerm" {
  features {}

  # Register only the resource providers this configuration uses.
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.Compute",
    "Microsoft.ContainerRegistry",
    "Microsoft.ContainerService",
    "Microsoft.Insights", # required by flow logs
    "Microsoft.Network",
    "Microsoft.Storage",
  ]
}

# Used only for resources azurerm does not support yet (AKS managed namespace).
provider "azapi" {}
