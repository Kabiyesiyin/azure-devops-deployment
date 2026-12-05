variable "container_image" {
  description = "Container image to deploy, including its digest"
  type        = string
}

resource "azurerm_container_app" "api" {
  name                         = "ca-azure-task-dev"
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  lifecycle {
    ignore_changes = [
      template[0].container[0].image,
      template[0].revision_suffix,
    ]
  }
  template {
    min_replicas = 0
    max_replicas = 1

    container {
      name   = "api"
      image  = var.container_image
      cpu    = 0.25
      memory = "0.5Gi"

      readiness_probe {
        transport = "HTTP"
        port      = 5000
        path      = "/health"
      }
    }
  }

  ingress {
    external_enabled           = true
    target_port                = 5000
    allow_insecure_connections = false

    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  tags = azurerm_resource_group.main.tags
}

output "app_url" {
  value = "https://${azurerm_container_app.api.ingress[0].fqdn}"
}
