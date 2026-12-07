terraform {
  backend "azurerm" {
    resource_group_name  = "rg-azure-task-tfstate"
    storage_account_name = "tfstatekabiy1796641085"
    container_name       = "tfstate"
    key                  = "azure-task-dev.tfstate"

    use_azuread_auth = true
    use_cli          = true
  }
}
