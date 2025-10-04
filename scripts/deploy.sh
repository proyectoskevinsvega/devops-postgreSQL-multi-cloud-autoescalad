#!/bin/bash

# Script de despliegue para PostgreSQL en AKS
# Este script automatiza el despliegue completo de PostgreSQL en Azure Kubernetes Service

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

# Verificar prerequisitos
check_prerequisites() {
    log "Verificando prerequisitos..."
    
    # Verificar Azure CLI
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado. Instálalo desde: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    fi
    
    # Verificar kubectl
    if ! command -v kubectl &> /dev/null; then
        error "kubectl no está instalado. Instálalo desde: https://kubernetes.io/docs/tasks/tools/"
    fi
    
    # Verificar Helm
    if ! command -v helm &> /dev/null; then
        error "Helm no está instalado. Instálalo desde: https://helm.sh/docs/intro/install/"
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        error "Terraform no está instalado. Instálalo desde: https://www.terraform.io/downloads.html"
    fi
    
    success "Todos los prerequisitos están instalados"
}

# Verificar login de Azure
check_azure_login() {
    log "Verificando login de Azure..."
    
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure. Ejecuta 'az login' primero"
    fi
    
    local subscription_id=$(az account show --query id -o tsv)
    local subscription_name=$(az account show --query name -o tsv)
    
    log "Subscription ID: $subscription_id"
    log "Subscription Name: $subscription_name"
    
    success "Login de Azure verificado"
}

# Desplegar infraestructura con Terraform
deploy_infrastructure() {
    log "Desplegando infraestructura con Terraform..."
    
    cd infra
    
    # Inicializar Terraform
    log "Inicializando Terraform..."
    terraform init
    
    # Validar configuración
    log "Validando configuración de Terraform..."
    terraform validate
    
    # Plan de despliegue
    log "Creando plan de despliegue..."
    terraform plan -out=tfplan
    
    # Aplicar plan
    log "Aplicando plan de despliegue..."
    terraform apply -auto-approve tfplan
    
    # Obtener outputs
    log "Obteniendo outputs de Terraform..."
    export AKS_CLUSTER_NAME=$(terraform output -raw aks_cluster_name)
    export RESOURCE_GROUP_NAME=$(terraform output -raw resource_group_name)
    export AKS_CLUSTER_FQDN=$(terraform output -raw aks_cluster_fqdn)
    
    cd ..
    
    success "Infraestructura desplegada correctamente"
}

# Configurar kubectl
configure_kubectl() {
    log "Configurando kubectl..."
    
    az aks get-credentials --resource-group $RESOURCE_GROUP_NAME --name $AKS_CLUSTER_NAME --overwrite-existing
    
    # Verificar conexión
    kubectl cluster-info
    
    success "kubectl configurado correctamente"
}

# Instalar Helm charts
install_helm_charts() {
    log "Instalando Helm charts..."
    
    # Agregar repositorio de Bitnami
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm repo update
    
    # Crear namespace
    kubectl apply -f k8s/namespace.yaml
    
    # Aplicar manifiestos de Kubernetes
    log "Aplicando manifiestos de Kubernetes..."
    kubectl apply -f k8s/serviceaccount.yaml
    kubectl apply -f k8s/secret.yaml
    kubectl apply -f k8s/pvc.yaml
    kubectl apply -f k8s/networkpolicy.yaml
    
    # Instalar PostgreSQL con Helm
    log "Instalando PostgreSQL con Helm..."
    helm install postgresql bitnami/postgresql \
        --namespace postgresql \
        --values charts/postgresql-values.yaml \
        --wait \
        --timeout=10m
    
    # Aplicar HPA
    kubectl apply -f k8s/hpa.yaml
    
    success "Helm charts instalados correctamente"
}

# Verificar despliegue
verify_deployment() {
    log "Verificando despliegue..."
    
    # Verificar pods
    log "Verificando pods de PostgreSQL..."
    kubectl get pods -n postgresql
    
    # Verificar servicios
    log "Verificando servicios..."
    kubectl get svc -n postgresql
    
    # Verificar PVCs
    log "Verificando PersistentVolumeClaims..."
    kubectl get pvc -n postgresql
    
    # Verificar HPA
    log "Verificando HorizontalPodAutoscaler..."
    kubectl get hpa -n postgresql
    
    # Verificar logs
    log "Verificando logs de PostgreSQL..."
    kubectl logs -n postgresql -l app.kubernetes.io/name=postgresql --tail=20
    
    success "Despliegue verificado correctamente"
}

# Obtener información de conexión
get_connection_info() {
    log "Obteniendo información de conexión..."
    
    # Obtener información del servicio
    local service_name=$(kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].metadata.name}')
    local service_ip=$(kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].spec.clusterIP}')
    local service_port=$(kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].spec.ports[0].port}')
    
    echo ""
    echo "=========================================="
    echo "INFORMACIÓN DE CONEXIÓN A POSTGRESQL"
    echo "=========================================="
    echo "Host: $service_name.postgresql.svc.cluster.local"
    echo "IP: $service_ip"
    echo "Puerto: $service_port"
    echo "Base de datos: appdb"
    echo "Usuario: postgres"
    echo "Contraseña: postgrespassword"
    echo ""
    echo "Cadena de conexión:"
    echo "postgresql://postgres:postgrespassword@$service_name.postgresql.svc.cluster.local:$service_port/appdb"
    echo ""
    echo "Para conectar desde dentro del clúster:"
    echo "kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env=\"PGPASSWORD=postgrespassword\" --command -- psql --host $service_name --port $service_port -U postgres -d appdb"
    echo "=========================================="
}

# Función principal
main() {
    log "Iniciando despliegue de PostgreSQL en AKS..."
    
    check_prerequisites
    check_azure_login
    deploy_infrastructure
    configure_kubectl
    install_helm_charts
    verify_deployment
    get_connection_info
    
    success "Despliegue de PostgreSQL completado exitosamente!"
    log "Puedes verificar el estado con: kubectl get all -n postgresql"
}

# Ejecutar función principal
main "$@"
