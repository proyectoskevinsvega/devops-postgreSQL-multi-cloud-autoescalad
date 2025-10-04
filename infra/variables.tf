# Variables para PostgreSQL en AKS

# Configuración básica
variable "resource_group_name" {
  description = "Nombre del Resource Group"
  type        = string
  default     = "rg-aks-postgresql-prod"
}

variable "location" {
  description = "Región de Azure"
  type        = string
  default     = "West Europe"
}

variable "cluster_name" {
  description = "Nombre del clúster AKS"
  type        = string
  default     = "aks-postgresql-cluster-prod"
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
  default     = "1.28"
}

# Configuración de nodos del sistema
variable "system_node_vm_size" {
  description = "Tamaño de VM para nodos del sistema"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "system_node_count" {
  description = "Número de nodos del sistema"
  type        = number
  default     = 1
}

# Configuración de nodos para PostgreSQL
variable "enable_postgresql_nodes" {
  description = "Habilitar nodos dedicados para PostgreSQL"
  type        = bool
  default     = true
}

variable "postgresql_node_vm_size" {
  description = "Tamaño de VM para nodos de PostgreSQL"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "postgresql_node_count" {
  description = "Número de nodos para PostgreSQL"
  type        = number
  default     = 2
}

variable "postgresql_min_nodes" {
  description = "Número mínimo de nodos para PostgreSQL"
  type        = number
  default     = 1
}

variable "postgresql_max_nodes" {
  description = "Número máximo de nodos para PostgreSQL"
  type        = number
  default     = 5
}

# Configuración de red
variable "network_plugin" {
  description = "Plugin de red para AKS"
  type        = string
  default     = "azure"
  validation {
    condition     = contains(["azure", "kubenet"], var.network_plugin)
    error_message = "El plugin de red debe ser 'azure' o 'kubenet'."
  }
}

# Configuración de autoescalado
variable "enable_auto_scaling" {
  description = "Habilitar autoescalado"
  type        = bool
  default     = true
}

variable "min_nodes" {
  description = "Número mínimo de nodos"
  type        = number
  default     = 1
}

variable "max_nodes" {
  description = "Número máximo de nodos"
  type        = number
  default     = 15
}

# Configuración de monitoreo
variable "enable_monitoring" {
  description = "Habilitar monitoreo con Azure Monitor"
  type        = bool
  default     = true
}

variable "enable_acr" {
  description = "Habilitar Azure Container Registry"
  type        = bool
  default     = true
}

# Configuración de Azure Database for PostgreSQL
variable "enable_azure_postgresql" {
  description = "Habilitar Azure Database for PostgreSQL Flexible Server"
  type        = bool
  default     = false
}

variable "postgresql_version" {
  description = "Versión de PostgreSQL"
  type        = string
  default     = "15"
  validation {
    condition     = contains(["11", "12", "13", "14", "15"], var.postgresql_version)
    error_message = "La versión de PostgreSQL debe ser 11, 12, 13, 14 o 15."
  }
}

variable "postgresql_sku_name" {
  description = "SKU de PostgreSQL"
  type        = string
  default     = "GP_Standard_D2s_v3"
}

variable "postgresql_storage_mb" {
  description = "Almacenamiento en MB para PostgreSQL"
  type        = number
  default     = 32768
}

variable "postgresql_backup_retention_days" {
  description = "Días de retención de backup"
  type        = number
  default     = 7
}

variable "postgresql_zone" {
  description = "Zona de disponibilidad para PostgreSQL"
  type        = string
  default     = "1"
}

variable "postgresql_high_availability_mode" {
  description = "Modo de alta disponibilidad"
  type        = string
  default     = "Disabled"
  validation {
    condition     = contains(["Disabled", "ZoneRedundant", "SameZone"], var.postgresql_high_availability_mode)
    error_message = "El modo de alta disponibilidad debe ser 'Disabled', 'ZoneRedundant' o 'SameZone'."
  }
}

variable "postgresql_admin_username" {
  description = "Usuario administrador de PostgreSQL"
  type        = string
  default     = "postgresadmin"
}

variable "postgresql_admin_password" {
  description = "Contraseña del administrador de PostgreSQL"
  type        = string
  sensitive   = true
  default     = "PostgreSQLAdmin123!"
}

variable "postgresql_database_name" {
  description = "Nombre de la base de datos"
  type        = string
  default     = "appdb"
}

# Tags
variable "tags" {
  description = "Tags para los recursos"
  type        = map(string)
  default = {
    Environment = "Production"
    Project     = "PostgreSQL-Cluster"
    ManagedBy   = "Terraform"
    Owner       = "DevOps Team"
    CostCenter  = "IT-Infrastructure"
  }
}
