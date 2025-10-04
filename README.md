# PostgreSQL Cluster Multi-Cloud (Azure AKS / AWS EKS)

Este proyecto despliega un **PostgreSQL Cluster** completamente funcional en **Azure Kubernetes Service (AKS)** y **Amazon Elastic Kubernetes Service (EKS)** con soporte de autoescalado horizontal y vertical, listo para producción.

## 🏗️ Arquitectura

- **Infraestructura**: Terraform para crear clústeres AKS/EKS con autoscaler
- **PostgreSQL**: Helm chart de Bitnami con persistencia y réplicas
- **Autoscaling**: HPA para pods y Cluster Autoscaler para nodos
- **Seguridad**: ServiceAccount, NetworkPolicies y Resource Limits
- **Monitoreo**: Integración con Azure Monitor/AWS CloudWatch y Prometheus
- **Multi-Cloud**: Soporte para Azure (AKS) y AWS (EKS)
- **Ejemplos**: Aplicaciones de ejemplo en múltiples lenguajes

## 📁 Estructura del Proyecto

```
postgreSQL/
├── infra/                     # Infraestructura Azure (Terraform)
│   ├── main.tf               # Configuración principal Azure
│   ├── variables.tf          # Variables de configuración Azure
│   ├── outputs.tf            # Outputs de Terraform Azure
│   └── terraform.tfvars.example # Ejemplo de variables Azure
├── terraform/                 # Infraestructura AWS (Terraform)
│   └── aws/                  # Configuración para AWS
│       ├── main.tf           # Configuración principal AWS
│       ├── variables.tf      # Variables de configuración AWS
│       └── outputs.tf        # Outputs de Terraform AWS
├── k8s/                      # Manifiestos de Kubernetes
│   ├── namespace.yaml
│   ├── serviceaccount.yaml
│   ├── secret.yaml
│   ├── pvc.yaml
│   ├── networkpolicy.yaml
│   └── hpa.yaml
├── charts/                   # Configuración de Helm
│   └── postgresql-values.yaml
├── scripts/                  # Scripts de automatización
│   ├── deploy.sh
│   ├── verify.sh
│   ├── setup-azure.sh
│   ├── install-prerequisites.sh
│   └── deploy-examples.sh
├── monitoring/               # Configuración de monitoreo
│   ├── prometheus-config.yaml
│   └── postgresql-monitoring.yaml
├── examples/                 # Ejemplos de aplicaciones
│   ├── nodejs-express/
│   ├── python-flask/
│   ├── java-spring/
│   ├── go-gin/
│   └── csharp-dotnet/
└── README.md
```

## 🚀 Despliegue Rápido

### Opción 1: Configuración Automática (Recomendado)
```bash
# 1. Instalar prerequisitos
./scripts/install-prerequisites.sh

# 2. Configurar Azure automáticamente
./scripts/setup-azure.sh

# 3. Desplegar infraestructura
./scripts/deploy.sh

# 4. Verificar el despliegue
./scripts/verify.sh

# 5. Desplegar aplicaciones de ejemplo
./scripts/deploy-examples.sh
```

### Opción 2: Configuración Manual
```bash
# 1. Configurar Azure CLI
az login
az account set --subscription "TU-SUBSCRIPTION-ID"

# 2. Configurar variables
cp infra/terraform.tfvars.example infra/terraform.tfvars
# Editar terraform.tfvars con tus valores

# 3. Desplegar infraestructura
./scripts/deploy.sh

# 4. Verificar el despliegue
./scripts/verify.sh
```

### Opción 3: Usando Makefile
```bash
# 1. Instalar prerequisitos
make install

# 2. Configurar Azure
make setup-azure

# 3. Desplegar todo
make deploy

# 4. Verificar despliegue
make verify
```

## 📊 Características

- ✅ PostgreSQL Cluster con persistencia y réplicas
- ✅ Persistencia habilitada con Azure Disk
- ✅ Autoescalado horizontal (HPA) basado en CPU/memoria
- ✅ Autoescalado de nodos con Cluster Autoscaler
- ✅ Seguridad con NetworkPolicies y ServiceAccount
- ✅ Monitoreo integrado con Azure Monitor y Prometheus
- ✅ Configuración lista para producción
- ✅ Ejemplos de aplicaciones en múltiples lenguajes

## 🔧 Requisitos

- Azure CLI instalado y configurado
- Terraform >= 1.0
- kubectl configurado
- Helm 3.x
- Docker (opcional, para ejemplos)

## 🔑 Configuración de Azure

### 1. Obtener Credenciales de Azure

#### **Opción A: Azure CLI (Recomendado)**
```bash
# Instalar Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Login en Azure
az login

# Ver tu subscription
az account show

# Configurar subscription por defecto
az account set --subscription "TU-SUBSCRIPTION-ID"
```

#### **Opción B: Service Principal (Para CI/CD)**
```bash
# Crear Service Principal
az ad sp create-for-rbac --name "aks-postgresql-sp" --role contributor --scopes /subscriptions/TU-SUBSCRIPTION-ID

# Configurar variables de entorno
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
```

### 2. Variables de Configuración

#### **Archivo: `infra/terraform.tfvars`**
```hcl
# Configuración básica
resource_group_name = "rg-aks-postgresql-prod"
location           = "West Europe"
cluster_name       = "aks-postgresql-cluster-prod"

# Versión de Kubernetes
kubernetes_version = "1.28"

# Configuración de nodos del sistema
system_node_vm_size = "Standard_D2s_v3"
system_node_count   = 1

# Configuración de nodos para PostgreSQL
postgresql_node_vm_size = "Standard_D4s_v3"
postgresql_node_count   = 2

# Tags personalizados
tags = {
  Environment = "Production"
  Project     = "PostgreSQL-Cluster"
  ManagedBy   = "Terraform"
  Owner       = "DevOps Team"
  CostCenter  = "IT-Infrastructure"
}

# Configuración de monitoreo
enable_monitoring = true
enable_acr        = true

# Configuración de red
network_plugin = "azure"

# Configuración de autoescalado
enable_auto_scaling = true
max_nodes          = 15
min_nodes         = 1
```

## 🔗 Conexión de Backend

### **Información de Conexión a PostgreSQL**
- **Host**: `postgresql.postgresql.svc.cluster.local`
- **Puerto**: `5432`
- **Base de datos**: `appdb`
- **Usuario**: `postgres`
- **Contraseña**: `postgrespassword`

### **Ejemplos de Conexión**
```bash
# Ver ejemplos completos
ls examples/

# Desplegar aplicaciones de ejemplo
./scripts/deploy-examples.sh all
```

### **Lenguajes Soportados**
- **Node.js/Express**: Ejemplo completo con pg
- **Python/Flask**: Ejemplo completo con psycopg2
- **Java/Spring Boot**: Ejemplo completo con Spring Data JPA
- **Go/Gin**: Ejemplo completo con lib/pq
- **C#/.NET**: Ejemplo completo con Npgsql

### **Configuración de Conexión**
```javascript
// Node.js
const { Pool } = require('pg');
const pool = new Pool({
  host: 'postgresql.postgresql.svc.cluster.local',
  port: 5432,
  database: 'appdb',
  user: 'postgres',
  password: 'postgrespassword'
});
```

```python
# Python
import psycopg2
conn = psycopg2.connect(
    host='postgresql.postgresql.svc.cluster.local',
    port=5432,
    database='appdb',
    user='postgres',
    password='postgrespassword'
)
```

```go
// Go
import "database/sql"
import _ "github.com/lib/pq"

connStr := "postgresql://postgres:postgrespassword@postgresql.postgresql.svc.cluster.local:5432/appdb?sslmode=disable"
db, err := sql.Open("postgres", connStr)
```

## 📈 Monitoreo

El proyecto incluye:
- Métricas de PostgreSQL con Prometheus
- Dashboards de Azure Monitor
- Alertas automáticas
- Logs centralizados

### **Métricas Disponibles**
- Conexiones activas
- Queries por segundo
- Uso de memoria
- Espacio en disco
- Locks y deadlocks
- Replicación lag
- Cache hit ratio

### **Alertas Configuradas**
- PostgreSQL está abajo
- Conexiones altas
- Espacio en disco bajo
- Queries lentas
- Deadlocks
- Replicación lag
- Cache hit ratio bajo

## 🛡️ Seguridad

- ServiceAccount dedicado para PostgreSQL
- NetworkPolicies restrictivas
- Resource Limits y Requests
- Secrets management con Azure Key Vault
- Encriptación en tránsito y en reposo

## 🔧 Troubleshooting

### **Problemas Comunes**

#### **PostgreSQL no se conecta**
```bash
# Verificar pods
kubectl get pods -n postgresql

# Verificar logs
kubectl logs -n postgresql -l app.kubernetes.io/name=postgresql

# Probar conexión manual
kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env="PGPASSWORD=postgrespassword" --command -- psql --host postgresql --port 5432 -U postgres -d appdb
```

#### **Problemas de recursos**
```bash
# Verificar uso de recursos
kubectl top pods -n postgresql

# Verificar eventos
kubectl get events -n postgresql --sort-by='.lastTimestamp'
```

#### **Problemas de red**
```bash
# Verificar servicios
kubectl get svc -n postgresql

# Verificar endpoints
kubectl get endpoints -n postgresql

# Verificar NetworkPolicies
kubectl get networkpolicy -n postgresql
```

## 📚 Documentación Adicional

### **Ejemplos de Aplicaciones**
- [Node.js con PostgreSQL](examples/nodejs-express/README.md)
- [Python Flask con PostgreSQL](examples/python-flask/README.md)
- [Java Spring con PostgreSQL](examples/java-spring/README.md)
- [Go Gin con PostgreSQL](examples/go-gin/README.md)
- [C# .NET con PostgreSQL](examples/csharp-dotnet/README.md)

### **Configuración Avanzada**
- [Configuración de Helm](charts/postgresql-values.yaml)
- [Monitoreo con Prometheus](monitoring/)
- [Scripts de automatización](scripts/)

## 🤝 Contribuciones

Las contribuciones son bienvenidas. Por favor:

1. Fork el proyecto
2. Crea una rama para tu feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📄 Licencia

Este proyecto está bajo la Licencia MIT. Ver el archivo [LICENSE](LICENSE) para más detalles.

## 🆘 Soporte

Si tienes problemas o preguntas:

1. Revisa la documentación
2. Busca en los issues existentes
3. Crea un nuevo issue con detalles del problema
4. Contacta al equipo de DevOps

## 🔄 Actualizaciones

### **v1.0.0** - Versión inicial
- Despliegue básico de PostgreSQL en AKS
- Configuración de Terraform
- Manifiestos de Kubernetes
- Scripts de automatización
- Ejemplos de aplicaciones
- Monitoreo con Prometheus
- Documentación completa

---
