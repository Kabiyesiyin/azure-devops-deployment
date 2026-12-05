resource "azurerm_user_assigned_identity" "github" {
  name                = "id-github-task-deploy"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  tags = azurerm_resource_group.main.tags
}

resource "azurerm_federated_identity_credential" "github_main" {
  name                = "github-main"
  resource_group_name = azurerm_resource_group.main.name
  parent_id           = azurerm_user_assigned_identity.github.id

  issuer   = "https://token.actions.githubusercontent.com"
  audience = ["api://AzureADTokenExchange"]
  subject  = "repo:Kabiyesiyin@105921333/azure-devops-deployment@1477554347:ref:refs/heads/main"
}

resource "azurerm_role_assignment" "github_deploy" {
  scope                = azurerm_container_app.api.id
  role_definition_name = "Container Apps Contributor"
  principal_id         = azurerm_user_assigned_identity.github.principal_id
  principal_type       = "ServicePrincipal"
}

output "github_azure_client_id" {
  value = azurerm_user_assigned_identity.github.client_id
}

output "github_azure_tenant_id" {
  value = azurerm_user_assigned_identity.github.tenant_id
}
