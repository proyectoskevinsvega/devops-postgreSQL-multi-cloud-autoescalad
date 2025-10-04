#!/bin/bash

# Script de configuración de Azure para PostgreSQL en AKS
# Este script configura Azure CLI y verifica los prerequisitos

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para logging
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✅ $1${NC}"
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ❌ $1${NC}"
    exit 1
}

# Verificar si Azure CLI está instalado
check_azure_cli() {
    log "Verificando Azure CLI..."
    
    if command -v az &> /dev/null; then
        local version=$(az version --query '"azure-cli"' -o tsv)
        success "Azure CLI está instalado (versión: $version)"
    else
        error "Azure CLI no está instalado. Instálalo desde: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    fi
}

# Instalar Azure CLI si no está instalado
install_azure_cli() {
    log "Instalando Azure CLI..."
    
    # Detectar sistema operativo
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        brew install azure-cli
    else
        error "Sistema operativo no soportado. Instala Azure CLI manualmente."
    fi
    
    success "Azure CLI instalado correctamente"
}

# Verificar login de Azure
check_azure_login() {
    log "Verificando login de Azure..."
    
    if az account show &> /dev/null; then
        local subscription_id=$(az account show --query id -o tsv)
        local subscription_name=$(az account show --query name -o tsv)
        local tenant_id=$(az account show --query tenantId -o tsv)
        
        success "Ya estás logueado en Azure"
        log "Subscription ID: $subscription_id"
        log "Subscription Name: $subscription_name"
        log "Tenant ID: $tenant_id"
    else
        warning "No estás logueado en Azure"
        log "Ejecutando 'az login'..."
        az login
    fi
}

# Configurar subscription por defecto
configure_subscription() {
    log "Configurando subscription por defecto..."
    
    local subscriptions=$(az account list --query '[].{Name:name, ID:id, State:state}' -o table)
    echo "Subscriptions disponibles:"
    echo "$subscriptions"
    echo ""
    
    read -p "Ingresa el ID de la subscription que deseas usar: " subscription_id
    
    if [ -n "$subscription_id" ]; then
        az account set --subscription "$subscription_id"
        success "Subscription configurada: $subscription_id"
    else
        warning "No se especificó subscription, usando la actual"
    fi
}

# Verificar permisos
check_permissions() {
    log "Verificando permisos de Azure..."
    
    local user=$(az account show --query user.name -o tsv)
    local subscription_id=$(az account show --query id -o tsv)
    
    log "Usuario: $user"
    log "Subscription: $subscription_id"
    
    # Verificar permisos de Contributor
    local contributor_permissions=$(az role assignment list --assignee "$user" --query '[?roleDefinitionName==`Contributor`]' -o tsv)
    
    if [ -n "$contributor_permissions" ]; then
        success "Permisos de Contributor verificados"
    else
        warning "No se encontraron permisos de Contributor"
        log "Puede que necesites permisos adicionales para crear recursos"
    fi
    
    # Verificar permisos de Owner
    local owner_permissions=$(az role assignment list --assignee "$user" --query '[?roleDefinitionName==`Owner`]' -o tsv)
    
    if [ -n "$owner_permissions" ]; then
        success "Permisos de Owner verificados"
    else
        warning "No se encontraron permisos de Owner"
    fi
}

# Verificar providers de Azure
check_providers() {
    log "Verificando providers de Azure..."
    
    local required_providers=("Microsoft.ContainerService" "Microsoft.Network" "Microsoft.Storage" "Microsoft.Compute")
    
    for provider in "${required_providers[@]}"; do
        local status=$(az provider show --namespace "$provider" --query registrationState -o tsv)
        
        if [ "$status" = "Registered" ]; then
            success "Provider $provider está registrado"
        else
            warning "Provider $provider no está registrado"
            log "Registrando provider $provider..."
            az provider register --namespace "$provider"
        fi
    done
}

# Configurar variables de entorno
configure_environment() {
    log "Configurando variables de entorno..."
    
    local subscription_id=$(az account show --query id -o tsv)
    local tenant_id=$(az account show --query tenantId -o tsv)
    
    echo "export ARM_SUBSCRIPTION_ID=\"$subscription_id\"" >> ~/.bashrc
    echo "export ARM_TENANT_ID=\"$tenant_id\"" >> ~/.bashrc
    echo "export ARM_USE_CLI=\"true\"" >> ~/.bashrc
    
    # Cargar variables en la sesión actual
    export ARM_SUBSCRIPTION_ID="$subscription_id"
    export ARM_TENANT_ID="$tenant_id"
    export ARM_USE_CLI="true"
    
    success "Variables de entorno configuradas"
    log "ARM_SUBSCRIPTION_ID: $subscription_id"
    log "ARM_TENANT_ID: $tenant_id"
    log "ARM_USE_CLI: true"
}

# Verificar prerequisitos adicionales
check_additional_prerequisites() {
    log "Verificando prerequisitos adicionales..."
    
    # Verificar kubectl
    if command -v kubectl &> /dev/null; then
        local version=$(kubectl version --client -o json | jq -r '.clientVersion.gitVersion')
        success "kubectl está instalado (versión: $version)"
    else
        warning "kubectl no está instalado. Instálalo desde: https://kubernetes.io/docs/tasks/tools/"
    fi
    
    # Verificar Helm
    if command -v helm &> /dev/null; then
        local version=$(helm version --short)
        success "Helm está instalado (versión: $version)"
    else
        warning "Helm no está instalado. Instálalo desde: https://helm.sh/docs/intro/install/"
    fi
    
    # Verificar Terraform
    if command -v terraform &> /dev/null; then
        local version=$(terraform version -json | jq -r '.terraform_version')
        success "Terraform está instalado (versión: $version)"
    else
        warning "Terraform no está instalado. Instálalo desde: https://www.terraform.io/downloads.html"
    fi
    
    # Verificar jq
    if command -v jq &> /dev/null; then
        success "jq está instalado"
    else
        warning "jq no está instalado. Instálalo con: sudo apt-get install jq (Ubuntu/Debian) o brew install jq (macOS)"
    fi
}

# Crear archivo de configuración
create_config_file() {
    log "Creando archivo de configuración..."
    
    local subscription_id=$(az account show --query id -o tsv)
    local tenant_id=$(az account show --query tenantId -o tsv)
    local location="West Europe"
    
    cat > azure-config.env << EOF
# Configuración de Azure para PostgreSQL en AKS
# Generado automáticamente el $(date)

# Información de Azure
ARM_SUBSCRIPTION_ID="$subscription_id"
ARM_TENANT_ID="$tenant_id"
ARM_USE_CLI="true"

# Configuración del proyecto
PROJECT_NAME="postgresql-aks"
RESOURCE_GROUP_NAME="rg-aks-postgresql-prod"
LOCATION="$location"
CLUSTER_NAME="aks-postgresql-cluster-prod"

# Configuración de PostgreSQL
POSTGRESQL_VERSION="15"
POSTGRESQL_ADMIN_USERNAME="postgresadmin"
POSTGRESQL_ADMIN_PASSWORD="PostgreSQLAdmin123!"
POSTGRESQL_DATABASE_NAME="appdb"

# Tags
TAGS='{"Environment":"Production","Project":"PostgreSQL-Cluster","ManagedBy":"Terraform","Owner":"DevOps Team","CostCenter":"IT-Infrastructure"}'
EOF
    
    success "Archivo de configuración creado: azure-config.env"
    log "Puedes cargar las variables con: source azure-config.env"
}

# Mostrar información de conexión
show_connection_info() {
    log "Información de conexión a Azure:"
    
    local subscription_id=$(az account show --query id -o tsv)
    local subscription_name=$(az account show --query name -o tsv)
    local tenant_id=$(az account show --query tenantId -o tsv)
    local user=$(az account show --query user.name -o tsv)
    
    echo ""
    echo "=========================================="
    echo "INFORMACIÓN DE AZURE"
    echo "=========================================="
    echo "Usuario: $user"
    echo "Subscription ID: $subscription_id"
    echo "Subscription Name: $subscription_name"
    echo "Tenant ID: $tenant_id"
    echo "=========================================="
    echo ""
}

# Función principal
main() {
    log "Iniciando configuración de Azure para PostgreSQL en AKS..."
    
    check_azure_cli || install_azure_cli
    check_azure_login
    configure_subscription
    check_permissions
    check_providers
    configure_environment
    check_additional_prerequisites
    create_config_file
    show_connection_info
    
    success "Configuración de Azure completada exitosamente!"
    log "Ahora puedes ejecutar: ./scripts/deploy.sh"
}

# Ejecutar función principal
main "$@"
