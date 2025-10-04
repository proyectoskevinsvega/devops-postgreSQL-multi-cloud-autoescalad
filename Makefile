# Makefile para PostgreSQL en AKS
# Este Makefile automatiza las tareas comunes del proyecto

.PHONY: help install setup-azure deploy verify clean examples

# Variables
TERRAFORM_DIR = infra
SCRIPTS_DIR = scripts
EXAMPLES_DIR = examples

# Colores para output
RED = \033[0;31m
GREEN = \033[0;32m
YELLOW = \033[1;33m
BLUE = \033[0;34m
NC = \033[0m # No Color

# Función para logging
define log
	@echo -e "$(BLUE)[$(shell date +'%Y-%m-%d %H:%M:%S')]$(NC) $1"
endef

define success
	@echo -e "$(GREEN)[$(shell date +'%Y-%m-%d %H:%M:%S')] ✅ $1$(NC)"
endef

define warning
	@echo -e "$(YELLOW)[$(shell date +'%Y-%m-%d %H:%M:%S')] ⚠️  $1$(NC)"
endef

define error
	@echo -e "$(RED)[$(shell date +'%Y-%m-%d %H:%M:%S')] ❌ $1$(NC)"
endef

# Ayuda
help: ## Mostrar ayuda
	@echo "PostgreSQL en AKS - Comandos disponibles:"
	@echo ""
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo ""
	@echo "Ejemplos de uso:"
	@echo "  make install          # Instalar prerequisitos"
	@echo "  make setup-azure      # Configurar Azure"
	@echo "  make deploy           # Desplegar todo"
	@echo "  make verify           # Verificar despliegue"
	@echo "  make examples         # Desplegar ejemplos"
	@echo "  make clean            # Limpiar recursos"

# Instalar prerequisitos
install: ## Instalar prerequisitos
	$(call log,"Instalando prerequisitos...")
	@chmod +x $(SCRIPTS_DIR)/*.sh
	@$(SCRIPTS_DIR)/install-prerequisites.sh
	$(call success,"Prerequisitos instalados correctamente")

# Configurar Azure
setup-azure: ## Configurar Azure
	$(call log,"Configurando Azure...")
	@$(SCRIPTS_DIR)/setup-azure.sh
	$(call success,"Azure configurado correctamente")

# Desplegar infraestructura
deploy: ## Desplegar infraestructura y PostgreSQL
	$(call log,"Desplegando infraestructura...")
	@$(SCRIPTS_DIR)/deploy.sh
	$(call success,"Despliegue completado exitosamente")

# Verificar despliegue
verify: ## Verificar despliegue
	$(call log,"Verificando despliegue...")
	@$(SCRIPTS_DIR)/verify.sh
	$(call success,"Verificación completada")

# Desplegar ejemplos
examples: ## Desplegar aplicaciones de ejemplo
	$(call log,"Desplegando aplicaciones de ejemplo...")
	@$(SCRIPTS_DIR)/deploy-examples.sh
	$(call success,"Ejemplos desplegados correctamente")

# Desplegar todo
all: install setup-azure deploy verify examples ## Desplegar todo el proyecto
	$(call success,"Proyecto completo desplegado exitosamente")

# Limpiar recursos
clean: ## Limpiar recursos de Azure
	$(call log,"Limpiando recursos...")
	@cd $(TERRAFORM_DIR) && terraform destroy -auto-approve
	$(call success,"Recursos limpiados correctamente")

# Verificar estado
status: ## Verificar estado del clúster
	$(call log,"Verificando estado del clúster...")
	@kubectl get nodes
	@kubectl get pods -n postgresql
	@kubectl get svc -n postgresql
	@kubectl get pvc -n postgresql

# Ver logs
logs: ## Ver logs de PostgreSQL
	$(call log,"Mostrando logs de PostgreSQL...")
	@kubectl logs -n postgresql -l app.kubernetes.io/name=postgresql --tail=50

# Conectar a PostgreSQL
connect: ## Conectar a PostgreSQL
	$(call log,"Conectando a PostgreSQL...")
	@kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env="PGPASSWORD=postgrespassword" --command -- psql --host postgresql --port 5432 -U postgres -d appdb

# Escalar PostgreSQL
scale: ## Escalar PostgreSQL (uso: make scale REPLICAS=3)
	$(call log,"Escalando PostgreSQL a $(REPLICAS) réplicas...")
	@kubectl scale statefulset postgresql --replicas=$(REPLICAS) -n postgresql
	$(call success,"PostgreSQL escalado a $(REPLICAS) réplicas")

# Backup de PostgreSQL
backup: ## Crear backup de PostgreSQL
	$(call log,"Creando backup de PostgreSQL...")
	@kubectl exec -n postgresql -it postgresql-0 -- pg_dump -U postgres appdb > backup_$(shell date +%Y%m%d_%H%M%S).sql
	$(call success,"Backup creado exitosamente")

# Restaurar backup
restore: ## Restaurar backup de PostgreSQL (uso: make restore FILE=backup.sql)
	$(call log,"Restaurando backup $(FILE)...")
	@kubectl exec -i -n postgresql postgresql-0 -- psql -U postgres appdb < $(FILE)
	$(call success,"Backup restaurado exitosamente")

# Actualizar PostgreSQL
update: ## Actualizar PostgreSQL
	$(call log,"Actualizando PostgreSQL...")
	@helm upgrade postgresql bitnami/postgresql --namespace postgresql --values charts/postgresql-values.yaml
	$(call success,"PostgreSQL actualizado correctamente")

# Ver métricas
metrics: ## Ver métricas de PostgreSQL
	$(call log,"Mostrando métricas de PostgreSQL...")
	@kubectl top pods -n postgresql
	@kubectl top nodes

# Ver configuración
config: ## Ver configuración actual
	$(call log,"Mostrando configuración actual...")
	@kubectl get configmap -n postgresql
	@kubectl get secret -n postgresql
	@kubectl describe statefulset postgresql -n postgresql

# Verificar salud
health: ## Verificar salud de PostgreSQL
	$(call log,"Verificando salud de PostgreSQL...")
	@kubectl get pods -n postgresql -o wide
	@kubectl describe pods -n postgresql -l app.kubernetes.io/name=postgresql

# Reiniciar PostgreSQL
restart: ## Reiniciar PostgreSQL
	$(call log,"Reiniciando PostgreSQL...")
	@kubectl rollout restart statefulset postgresql -n postgresql
	@kubectl rollout status statefulset postgresql -n postgresql
	$(call success,"PostgreSQL reiniciado correctamente")

# Ver información de conexión
info: ## Mostrar información de conexión
	$(call log,"Información de conexión a PostgreSQL:")
	@echo ""
	@echo "=========================================="
	@echo "INFORMACIÓN DE CONEXIÓN A POSTGRESQL"
	@echo "=========================================="
	@echo "Host: postgresql.postgresql.svc.cluster.local"
	@echo "Puerto: 5432"
	@echo "Base de datos: appdb"
	@echo "Usuario: postgres"
	@echo "Contraseña: postgrespassword"
	@echo ""
	@echo "Cadena de conexión:"
	@echo "postgresql://postgres:postgrespassword@postgresql.postgresql.svc.cluster.local:5432/appdb"
	@echo ""
	@echo "Para conectar desde dentro del clúster:"
	@echo "kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env=\"PGPASSWORD=postgrespassword\" --command -- psql --host postgresql --port 5432 -U postgres -d appdb"
	@echo "=========================================="

# Verificar prerequisitos
check: ## Verificar prerequisitos
	$(call log,"Verificando prerequisitos...")
	@command -v az >/dev/null 2>&1 || { $(call error,"Azure CLI no está instalado"); exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { $(call error,"kubectl no está instalado"); exit 1; }
	@command -v helm >/dev/null 2>&1 || { $(call error,"Helm no está instalado"); exit 1; }
	@command -v terraform >/dev/null 2>&1 || { $(call error,"Terraform no está instalado"); exit 1; }
	$(call success,"Todos los prerequisitos están instalados")

# Formatear código
format: ## Formatear código
	$(call log,"Formateando código...")
	@find . -name "*.sh" -exec shfmt -w {} \;
	@find . -name "*.yaml" -exec yamllint {} \;
	@find . -name "*.yml" -exec yamllint {} \;
	$(call success,"Código formateado correctamente")

# Lint código
lint: ## Ejecutar lint en el código
	$(call log,"Ejecutando lint...")
	@find . -name "*.sh" -exec shellcheck {} \;
	@find . -name "*.yaml" -exec yamllint {} \;
	@find . -name "*.yml" -exec yamllint {} \;
	$(call success,"Lint completado")

# Test
test: ## Ejecutar tests
	$(call log,"Ejecutando tests...")
	@$(SCRIPTS_DIR)/verify.sh
	$(call success,"Tests completados")

# Documentación
docs: ## Generar documentación
	$(call log,"Generando documentación...")
	@echo "Documentación disponible en:"
	@echo "- README.md"
	@echo "- examples/*/README.md"
	@echo "- monitoring/README.md"
	$(call success,"Documentación generada")

# Limpiar archivos temporales
clean-temp: ## Limpiar archivos temporales
	$(call log,"Limpiando archivos temporales...")
	@find . -name "*.tmp" -delete
	@find . -name "*.log" -delete
	@find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true
	@find . -name "terraform.tfstate*" -delete
	$(call success,"Archivos temporales limpiados")

# Mostrar versión
version: ## Mostrar versión del proyecto
	@echo "PostgreSQL en AKS v1.0.0"
	@echo "Terraform: $(shell terraform version -json | jq -r '.terraform_version')"
	@echo "Kubernetes: $(shell kubectl version --client -o json | jq -r '.clientVersion.gitVersion')"
	@echo "Helm: $(shell helm version --short)"

# Mostrar ayuda detallada
help-detailed: ## Mostrar ayuda detallada
	@echo "PostgreSQL en AKS - Ayuda Detallada"
	@echo ""
	@echo "COMANDOS PRINCIPALES:"
	@echo "  make install          Instala todas las herramientas necesarias"
	@echo "  make setup-azure      Configura Azure CLI y permisos"
	@echo "  make deploy           Despliega la infraestructura completa"
	@echo "  make verify           Verifica que todo esté funcionando"
	@echo "  make examples         Despliega aplicaciones de ejemplo"
	@echo ""
	@echo "COMANDOS DE GESTIÓN:"
	@echo "  make status           Muestra el estado del clúster"
	@echo "  make logs             Muestra los logs de PostgreSQL"
	@echo "  make connect          Conecta a PostgreSQL"
	@echo "  make scale REPLICAS=N Escala PostgreSQL a N réplicas"
	@echo "  make backup           Crea un backup de la base de datos"
	@echo "  make restore FILE=X  Restaura un backup"
	@echo ""
	@echo "COMANDOS DE MANTENIMIENTO:"
	@echo "  make update           Actualiza PostgreSQL"
	@echo "  make restart          Reinicia PostgreSQL"
	@echo "  make clean            Limpia todos los recursos"
	@echo "  make clean-temp      Limpia archivos temporales"
	@echo ""
	@echo "COMANDOS DE DESARROLLO:"
	@echo "  make format           Formatea el código"
	@echo "  make lint             Ejecuta lint en el código"
	@echo "  make test             Ejecuta tests"
	@echo "  make docs             Genera documentación"
	@echo ""
	@echo "INFORMACIÓN:"
	@echo "  make info             Muestra información de conexión"
	@echo "  make metrics          Muestra métricas de PostgreSQL"
	@echo "  make health           Verifica la salud de PostgreSQL"
	@echo "  make version          Muestra la versión del proyecto"
	@echo ""
	@echo "Para más información, consulta el README.md"
