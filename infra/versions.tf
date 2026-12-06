terraform {
  required_version = "~> 1.17"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.15"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.14"
    }
  }

  # Storage account is created by bootstrap/bootstrap-state.ps1.
  backend "azurerm" {
    resource_group_name  = "rg-iacapp-tfstate"
    storage_account_name = "stiacapptfstateds"
    container_name       = "tfstate"
    key                  = "iacapp.tfstate"
    use_azuread_auth     = true
  }
}
