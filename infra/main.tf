# Configuración de Terraform para PostgreSQL en AKS
terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 2.0"
    }
  }
}

# Configurar el proveedor de Azure
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Crear Resource Group
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# Crear Virtual Network
resource "azurerm_virtual_network" "main" {
  name                = "${var.cluster_name}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tags                = var.tags
}

# Crear Subnet para AKS
resource "azurerm_subnet" "aks" {
  name                 = "${var.cluster_name}-aks-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name  = azurerm_virtual_network.main.name
  address_prefixes      = ["10.0.1.0/24"]
}

# Crear Subnet para PostgreSQL (si se usa Azure Database for PostgreSQL)
resource "azurerm_subnet" "postgresql" {
  name                 = "${var.cluster_name}-postgresql-subnet"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.2.0/24"]
}

# Crear Azure Container Registry (opcional)
resource "azurerm_container_registry" "main" {
  count               = var.enable_acr ? 1 : 0
  name                = "${replace(var.cluster_name, "-", "")}acr"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = true
  tags                = var.tags
}

# Crear Log Analytics Workspace para monitoreo
resource "azurerm_log_analytics_workspace" "main" {
  count               = var.enable_monitoring ? 1 : 0
  name                = "${var.cluster_name}-logs"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.tags
}

# Crear Service Principal para AKS
resource "azuread_application" "aks" {
  display_name = "${var.cluster_name}-sp"
}

resource "azuread_service_principal" "aks" {
  application_id = azuread_application.aks.application_id
}

resource "azuread_service_principal_password" "aks" {
  service_principal_id = azuread_service_principal.aks.object_id
}

# Asignar permisos al Service Principal
resource "azurerm_role_assignment" "aks_contributor" {
  scope                = azurerm_resource_group.main.id
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.aks.object_id
}

# Crear AKS Cluster
resource "azurerm_kubernetes_cluster" "main" {
  name                = var.cluster_name
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = var.cluster_name
  kubernetes_version  = var.kubernetes_version
  node_resource_group = "${var.cluster_name}-nodes"

  # Configuración de red
  network_profile {
    network_plugin = var.network_plugin
    network_policy = "azure"
  }

  # Configuración de identidad
  identity {
    type = "SystemAssigned"
  }

  # Configuración de Service Principal
  service_principal {
    client_id     = azuread_service_principal.aks.application_id
    client_secret = azuread_service_principal_password.aks.value
  }

  # Nodos del sistema
  default_node_pool {
    name                = "system"
    vm_size             = var.system_node_vm_size
    node_count          = var.system_node_count
    vnet_subnet_id      = azurerm_subnet.aks.id
    enable_auto_scaling = var.enable_auto_scaling
    min_count           = var.min_nodes
    max_count           = var.max_nodes
    max_pods            = 30
    os_disk_size_gb     = 50
    tags                = var.tags
  }

  # Nodos dedicados para PostgreSQL
  dynamic "node_pool" {
    for_each = var.enable_postgresql_nodes ? [1] : []
    content {
      name                = "postgresql"
      vm_size             = var.postgresql_node_vm_size
      node_count          = var.postgresql_node_count
      vnet_subnet_id      = azurerm_subnet.aks.id
      enable_auto_scaling = var.enable_auto_scaling
      min_count           = var.postgresql_min_nodes
      max_count           = var.postgresql_max_nodes
      max_pods            = 30
      os_disk_size_gb     = 100
      node_taints         = ["postgresql=true:NoSchedule"]
      tags                = merge(var.tags, { "workload" = "postgresql" })
    }
  }

  # Configuración de monitoreo
  dynamic "oms_agent" {
    for_each = var.enable_monitoring ? [1] : []
    content {
      log_analytics_workspace_id = azurerm_log_analytics_workspace.main[0].id
    }
  }

  # Configuración de addons
  addon_profile {
    azure_policy {
      enabled = true
    }
    http_application_routing {
      enabled = false
    }
    kube_dashboard {
      enabled = false
    }
    oms_agent {
      enabled                    = var.enable_monitoring
      log_analytics_workspace_id = var.enable_monitoring ? azurerm_log_analytics_workspace.main[0].id : null
    }
  }

  tags = var.tags

  depends_on = [
    azurerm_role_assignment.aks_contributor
  ]
}

# Asignar permisos de ACR al AKS
resource "azurerm_role_assignment" "aks_acr" {
  count                = var.enable_acr ? 1 : 0
  scope                = azurerm_container_registry.main[0].id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}

# Crear Azure Database for PostgreSQL Flexible Server (opcional)
resource "azurerm_postgresql_flexible_server" "main" {
  count               = var.enable_azure_postgresql ? 1 : 0
  name                = "${var.cluster_name}-postgresql"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  version             = var.postgresql_version
  sku_name            = var.postgresql_sku_name
  storage_mb          = var.postgresql_storage_mb
  backup_retention_days = var.postgresql_backup_retention_days

  administrator_login    = var.postgresql_admin_username
  administrator_password = var.postgresql_admin_password

  zone                   = var.postgresql_zone
  high_availability {
    mode = var.postgresql_high_availability_mode
  }

  maintenance_window {
    day_of_week  = 0
    start_hour   = 8
    start_minute = 0
  }

  tags = var.tags
}

# Crear base de datos
resource "azurerm_postgresql_flexible_server_database" "main" {
  count       = var.enable_azure_postgresql ? 1 : 0
  name        = var.postgresql_database_name
  server_id   = azurerm_postgresql_flexible_server.main[0].id
  collation   = "en_US.utf8"
  charset     = "utf8"
}

# Configurar firewall para PostgreSQL
resource "azurerm_postgresql_flexible_server_firewall_rule" "aks" {
  count            = var.enable_azure_postgresql ? 1 : 0
  name             = "AllowAKS"
  server_id        = azurerm_postgresql_flexible_server.main[0].id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "255.255.255.255"
}
