# Outputs para PostgreSQL en AKS

# Información del Resource Group
output "resource_group_name" {
  description = "Nombre del Resource Group"
  value       = azurerm_resource_group.main.name
}

output "resource_group_location" {
  description = "Ubicación del Resource Group"
  value       = azurerm_resource_group.main.location
}

# Información del AKS Cluster
output "aks_cluster_name" {
  description = "Nombre del clúster AKS"
  value       = azurerm_kubernetes_cluster.main.name
}

output "aks_cluster_id" {
  description = "ID del clúster AKS"
  value       = azurerm_kubernetes_cluster.main.id
}

output "aks_cluster_fqdn" {
  description = "FQDN del clúster AKS"
  value       = azurerm_kubernetes_cluster.main.fqdn
}

output "aks_cluster_private_fqdn" {
  description = "FQDN privado del clúster AKS"
  value       = azurerm_kubernetes_cluster.main.private_fqdn
}

output "aks_cluster_portal_fqdn" {
  description = "FQDN del portal del clúster AKS"
  value       = azurerm_kubernetes_cluster.main.portal_fqdn
}

# Información de conexión a AKS
output "kube_config" {
  description = "Configuración de kubectl"
  value       = azurerm_kubernetes_cluster.main.kube_config_raw
  sensitive   = true
}

output "kube_config_host" {
  description = "Host del clúster Kubernetes"
  value       = azurerm_kubernetes_cluster.main.kube_config[0].host
}

output "kube_config_client_certificate" {
  description = "Certificado de cliente"
  value       = azurerm_kubernetes_cluster.main.kube_config[0].client_certificate
  sensitive   = true
}

output "kube_config_client_key" {
  description = "Clave de cliente"
  value       = azurerm_kubernetes_cluster.main.kube_config[0].client_key
  sensitive   = true
}

output "kube_config_cluster_ca_certificate" {
  description = "Certificado CA del clúster"
  value       = azurerm_kubernetes_cluster.main.kube_config[0].cluster_ca_certificate
  sensitive   = true
}

# Información de red
output "vnet_id" {
  description = "ID de la Virtual Network"
  value       = azurerm_virtual_network.main.id
}

output "vnet_name" {
  description = "Nombre de la Virtual Network"
  value       = azurerm_virtual_network.main.name
}

output "aks_subnet_id" {
  description = "ID de la subnet de AKS"
  value       = azurerm_subnet.aks.id
}

output "postgresql_subnet_id" {
  description = "ID de la subnet de PostgreSQL"
  value       = azurerm_subnet.postgresql.id
}

# Información de Azure Container Registry
output "acr_name" {
  description = "Nombre del Azure Container Registry"
  value       = var.enable_acr ? azurerm_container_registry.main[0].name : null
}

output "acr_login_server" {
  description = "Servidor de login del ACR"
  value       = var.enable_acr ? azurerm_container_registry.main[0].login_server : null
}

output "acr_admin_username" {
  description = "Usuario administrador del ACR"
  value       = var.enable_acr ? azurerm_container_registry.main[0].admin_username : null
  sensitive   = true
}

output "acr_admin_password" {
  description = "Contraseña del administrador del ACR"
  value       = var.enable_acr ? azurerm_container_registry.main[0].admin_password : null
  sensitive   = true
}

# Información de monitoreo
output "log_analytics_workspace_id" {
  description = "ID del Log Analytics Workspace"
  value       = var.enable_monitoring ? azurerm_log_analytics_workspace.main[0].id : null
}

output "log_analytics_workspace_name" {
  description = "Nombre del Log Analytics Workspace"
  value       = var.enable_monitoring ? azurerm_log_analytics_workspace.main[0].name : null
}

# Información de Azure Database for PostgreSQL
output "postgresql_server_name" {
  description = "Nombre del servidor PostgreSQL"
  value       = var.enable_azure_postgresql ? azurerm_postgresql_flexible_server.main[0].name : null
}

output "postgresql_server_fqdn" {
  description = "FQDN del servidor PostgreSQL"
  value       = var.enable_azure_postgresql ? azurerm_postgresql_flexible_server.main[0].fqdn : null
}

output "postgresql_server_id" {
  description = "ID del servidor PostgreSQL"
  value       = var.enable_azure_postgresql ? azurerm_postgresql_flexible_server.main[0].id : null
}

output "postgresql_database_name" {
  description = "Nombre de la base de datos"
  value       = var.enable_azure_postgresql ? azurerm_postgresql_flexible_server_database.main[0].name : null
}

# Información de conexión a PostgreSQL
output "postgresql_connection_string" {
  description = "Cadena de conexión a PostgreSQL"
  value       = var.enable_azure_postgresql ? "postgresql://${var.postgresql_admin_username}:${var.postgresql_admin_password}@${azurerm_postgresql_flexible_server.main[0].fqdn}:5432/${var.postgresql_database_name}" : null
  sensitive   = true
}

# Comandos útiles
output "kubectl_config_command" {
  description = "Comando para configurar kubectl"
  value       = "az aks get-credentials --resource-group ${azurerm_resource_group.main.name} --name ${azurerm_kubernetes_cluster.main.name}"
}

output "helm_install_command" {
  description = "Comando para instalar Helm"
  value       = "helm repo add bitnami https://charts.bitnami.com/bitnami && helm repo update"
}

output "postgresql_helm_install_command" {
  description = "Comando para instalar PostgreSQL con Helm"
  value       = "helm install postgresql bitnami/postgresql --namespace postgresql --create-namespace --values charts/postgresql-values.yaml"
}
