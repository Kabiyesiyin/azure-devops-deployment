terraform {
  required_version = ">= 1.5, < 2.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}

resource "azurerm_resource_group" "main" {
  name     = "rg-azure-task-dev"
  location = "eastus"

  tags = {
    project     = "azure-task-api"
    environment = "dev"
    managed_by  = "terraform"
  }
}

output "resource_group_name" {
  value = azurerm_resource_group.main.name
}
