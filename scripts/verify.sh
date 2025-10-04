#!/bin/bash

# Script de verificación para PostgreSQL en AKS
# Este script verifica el estado del despliegue de PostgreSQL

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
}

# Verificar namespace
check_namespace() {
    log "Verificando namespace de PostgreSQL..."
    
    if kubectl get namespace postgresql &> /dev/null; then
        success "Namespace 'postgresql' existe"
    else
        error "Namespace 'postgresql' no existe"
        return 1
    fi
}

# Verificar pods
check_pods() {
    log "Verificando pods de PostgreSQL..."
    
    local pods=$(kubectl get pods -n postgresql -l app.kubernetes.io/name=postgresql --no-headers | wc -l)
    
    if [ $pods -gt 0 ]; then
        success "Se encontraron $pods pod(s) de PostgreSQL"
        
        # Verificar estado de los pods
        kubectl get pods -n postgresql -l app.kubernetes.io/name=postgresql
        
        # Verificar que todos los pods estén en estado Running
        local running_pods=$(kubectl get pods -n postgresql -l app.kubernetes.io/name=postgresql --field-selector=status.phase=Running --no-headers | wc -l)
        
        if [ $running_pods -eq $pods ]; then
            success "Todos los pods están en estado Running"
        else
            warning "Algunos pods no están en estado Running"
            kubectl describe pods -n postgresql -l app.kubernetes.io/name=postgresql
        fi
    else
        error "No se encontraron pods de PostgreSQL"
        return 1
    fi
}

# Verificar servicios
check_services() {
    log "Verificando servicios de PostgreSQL..."
    
    local services=$(kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql --no-headers | wc -l)
    
    if [ $services -gt 0 ]; then
        success "Se encontraron $services servicio(s) de PostgreSQL"
        kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql
        
        # Verificar endpoints
        local endpoints=$(kubectl get endpoints -n postgresql -l app.kubernetes.io/name=postgresql --no-headers | wc -l)
        if [ $endpoints -gt 0 ]; then
            success "Endpoints configurados correctamente"
        else
            warning "No se encontraron endpoints"
        fi
    else
        error "No se encontraron servicios de PostgreSQL"
        return 1
    fi
}

# Verificar PVCs
check_pvcs() {
    log "Verificando PersistentVolumeClaims..."
    
    local pvcs=$(kubectl get pvc -n postgresql --no-headers | wc -l)
    
    if [ $pvcs -gt 0 ]; then
        success "Se encontraron $pvc(s) PVC(s)"
        kubectl get pvc -n postgresql
        
        # Verificar que todos los PVCs estén en estado Bound
        local bound_pvcs=$(kubectl get pvc -n postgresql --field-selector=status.phase=Bound --no-headers | wc -l)
        
        if [ $bound_pvcs -eq $pvcs ]; then
            success "Todos los PVCs están en estado Bound"
        else
            warning "Algunos PVCs no están en estado Bound"
        fi
    else
        warning "No se encontraron PVCs"
    fi
}

# Verificar HPA
check_hpa() {
    log "Verificando HorizontalPodAutoscaler..."
    
    if kubectl get hpa -n postgresql postgresql-hpa &> /dev/null; then
        success "HPA 'postgresql-hpa' existe"
        kubectl get hpa -n postgresql postgresql-hpa
        
        # Verificar métricas
        local metrics=$(kubectl get hpa -n postgresql postgresql-hpa -o jsonpath='{.status.conditions[?(@.type=="AbleToScale")].status}')
        if [ "$metrics" = "True" ]; then
            success "HPA puede escalar correctamente"
        else
            warning "HPA puede tener problemas para escalar"
        fi
    else
        warning "HPA 'postgresql-hpa' no existe"
    fi
}

# Verificar conectividad
check_connectivity() {
    log "Verificando conectividad a PostgreSQL..."
    
    # Obtener información del servicio
    local service_name=$(kubectl get svc -n postgresql -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
    
    if [ -n "$service_name" ]; then
        log "Probando conexión a PostgreSQL..."
        
        # Crear pod temporal para probar conexión
        kubectl run postgresql-test --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env="PGPASSWORD=postgrespassword" --command -- psql --host $service_name --port 5432 -U postgres -d appdb -c "SELECT version();" &> /dev/null
        
        if [ $? -eq 0 ]; then
            success "Conexión a PostgreSQL exitosa"
        else
            error "No se pudo conectar a PostgreSQL"
            return 1
        fi
    else
        error "No se pudo obtener información del servicio de PostgreSQL"
        return 1
    fi
}

# Verificar logs
check_logs() {
    log "Verificando logs de PostgreSQL..."
    
    local pods=$(kubectl get pods -n postgresql -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[*].metadata.name}')
    
    if [ -n "$pods" ]; then
        for pod in $pods; do
            log "Logs del pod $pod:"
            kubectl logs -n postgresql $pod --tail=10
            echo ""
        done
    else
        warning "No se encontraron pods para verificar logs"
    fi
}

# Verificar recursos
check_resources() {
    log "Verificando uso de recursos..."
    
    kubectl top pods -n postgresql 2>/dev/null || warning "No se pudo obtener métricas de recursos (metrics-server puede no estar instalado)"
    kubectl top nodes 2>/dev/null || warning "No se pudo obtener métricas de nodos"
}

# Verificar configuración de red
check_network() {
    log "Verificando configuración de red..."
    
    # Verificar NetworkPolicy
    if kubectl get networkpolicy -n postgresql postgresql-network-policy &> /dev/null; then
        success "NetworkPolicy 'postgresql-network-policy' existe"
    else
        warning "NetworkPolicy 'postgresql-network-policy' no existe"
    fi
    
    # Verificar ServiceAccount
    if kubectl get serviceaccount -n postgresql postgresql-sa &> /dev/null; then
        success "ServiceAccount 'postgresql-sa' existe"
    else
        warning "ServiceAccount 'postgresql-sa' no existe"
    fi
}

# Verificar Helm release
check_helm_release() {
    log "Verificando Helm release..."
    
    if helm list -n postgresql | grep -q postgresql; then
        success "Helm release 'postgresql' existe"
        helm status postgresql -n postgresql
    else
        error "Helm release 'postgresql' no existe"
        return 1
    fi
}

# Función principal
main() {
    log "Iniciando verificación de PostgreSQL en AKS..."
    
    local failed_checks=0
    
    # Ejecutar verificaciones
    check_namespace || ((failed_checks++))
    check_pods || ((failed_checks++))
    check_services || ((failed_checks++))
    check_pvcs || ((failed_checks++))
    check_hpa || ((failed_checks++))
    check_connectivity || ((failed_checks++))
    check_helm_release || ((failed_checks++))
    check_network || ((failed_checks++))
    
    # Verificaciones opcionales
    check_logs
    check_resources
    
    echo ""
    echo "=========================================="
    echo "RESUMEN DE VERIFICACIÓN"
    echo "=========================================="
    
    if [ $failed_checks -eq 0 ]; then
        success "Todas las verificaciones pasaron correctamente"
        echo ""
        echo "PostgreSQL está funcionando correctamente en AKS!"
        echo ""
        echo "Para conectarte a PostgreSQL:"
        echo "kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env=\"PGPASSWORD=postgrespassword\" --command -- psql --host postgresql --port 5432 -U postgres -d appdb"
    else
        error "$failed_checks verificación(es) fallaron"
        echo ""
        echo "Revisa los errores anteriores y ejecuta:"
        echo "kubectl get all -n postgresql"
        echo "kubectl describe pods -n postgresql"
    fi
    
    echo "=========================================="
}

# Ejecutar función principal
main "$@"
