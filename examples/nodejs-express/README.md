# Node.js con PostgreSQL en AKS

Este ejemplo muestra cómo conectar una aplicación Node.js con PostgreSQL en Azure Kubernetes Service (AKS).

## 🚀 Características

- **Framework**: Express.js
- **Base de datos**: PostgreSQL
- **ORM**: pg (PostgreSQL client para Node.js)
- **Seguridad**: Helmet, CORS
- **Logging**: Morgan
- **Docker**: Containerizado y listo para producción
- **Kubernetes**: Manifiestos incluidos

## 📁 Estructura del Proyecto

```
├── app.js                 # Aplicación principal
├── package.json          # Dependencias de Node.js
├── Dockerfile            # Imagen de Docker
├── env.example          # Variables de entorno de ejemplo
├── k8s/                  # Manifiestos de Kubernetes
│   ├── deployment.yaml
│   ├── service.yaml
│   └── configmap.yaml
└── README.md             # Este archivo
```

## 🛠️ Instalación y Uso

### 1. Instalar dependencias

```bash
npm install
```

### 2. Configurar variables de entorno

```bash
cp env.example .env
# Editar .env con tus valores
```

### 3. Ejecutar en desarrollo

```bash
npm run dev
```

### 4. Ejecutar en producción

```bash
npm start
```

### 5. Construir imagen Docker

```bash
docker build -t nodejs-postgresql-app .
```

### 6. Ejecutar con Docker

```bash
docker run -p 3000:3000 \
  -e POSTGRES_HOST=postgresql.postgresql.svc.cluster.local \
  -e POSTGRES_PORT=5432 \
  -e POSTGRES_DB=appdb \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgrespassword \
  nodejs-postgresql-app
```

## 🔗 API Endpoints

### Información general
- `GET /` - Información de la API
- `GET /health` - Estado de salud de la aplicación y base de datos

### Usuarios
- `GET /api/users` - Obtener todos los usuarios
- `POST /api/users` - Crear nuevo usuario
- `GET /api/users/:id` - Obtener usuario por ID
- `PUT /api/users/:id` - Actualizar usuario
- `DELETE /api/users/:id` - Eliminar usuario

### Pruebas
- `GET /api/test` - Probar conexión a PostgreSQL

## 📊 Ejemplos de Uso

### Crear usuario

```bash
curl -X POST http://localhost:3000/api/users \
  -H "Content-Type: application/json" \
  -d '{"username": "johndoe", "email": "john@example.com"}'
```

### Obtener usuarios

```bash
curl http://localhost:3000/api/users
```

### Probar conexión

```bash
curl http://localhost:3000/api/test
```

## 🐳 Despliegue en Kubernetes

### 1. Crear namespace

```bash
kubectl create namespace applications
```

### 2. Aplicar manifiestos

```bash
kubectl apply -f k8s/
```

### 3. Verificar despliegue

```bash
kubectl get all -n applications
```

### 4. Acceder a la aplicación

```bash
kubectl port-forward -n applications svc/nodejs-postgresql-app 3000:3000
```

## 🔧 Configuración

### Variables de Entorno

| Variable | Descripción | Valor por defecto |
|----------|-------------|-------------------|
| `PORT` | Puerto del servidor | 3000 |
| `NODE_ENV` | Entorno de ejecución | production |
| `POSTGRES_HOST` | Host de PostgreSQL | postgresql.postgresql.svc.cluster.local |
| `POSTGRES_PORT` | Puerto de PostgreSQL | 5432 |
| `POSTGRES_DB` | Nombre de la base de datos | appdb |
| `POSTGRES_USER` | Usuario de PostgreSQL | postgres |
| `POSTGRES_PASSWORD` | Contraseña de PostgreSQL | postgrespassword |

### Configuración de PostgreSQL

La aplicación espera que exista una tabla `users` en el esquema `app_schema`:

```sql
CREATE SCHEMA IF NOT EXISTS app_schema;

CREATE TABLE IF NOT EXISTS app_schema.users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## 🚨 Troubleshooting

### Error de conexión a PostgreSQL

1. Verificar que PostgreSQL esté funcionando:
   ```bash
   kubectl get pods -n postgresql
   ```

2. Verificar la configuración de red:
   ```bash
   kubectl get svc -n postgresql
   ```

3. Probar conexión manual:
   ```bash
   kubectl run postgresql-client --rm --tty -i --restart='Never' --namespace postgresql --image postgres:15 --env="PGPASSWORD=postgrespassword" --command -- psql --host postgresql --port 5432 -U postgres -d appdb
   ```

### Error de permisos

1. Verificar que el usuario tenga permisos en el esquema:
   ```sql
   GRANT ALL ON SCHEMA app_schema TO postgres;
   GRANT ALL ON ALL TABLES IN SCHEMA app_schema TO postgres;
   ```

### Error de recursos

1. Verificar límites de recursos:
   ```bash
   kubectl describe pod -n applications -l app=nodejs-postgresql-app
   ```

2. Ajustar recursos en el deployment si es necesario.

## 📈 Monitoreo

### Health Checks

La aplicación incluye health checks automáticos:

- **Liveness**: Verifica que la aplicación esté funcionando
- **Readiness**: Verifica que la aplicación esté lista para recibir tráfico
- **Health**: Verifica la conexión a PostgreSQL

### Logs

```bash
# Ver logs de la aplicación
kubectl logs -n applications -l app=nodejs-postgresql-app

# Ver logs en tiempo real
kubectl logs -n applications -l app=nodejs-postgresql-app -f
```

### Métricas

La aplicación expone métricas básicas en el endpoint `/health`:

```json
{
  "status": "healthy",
  "database": "connected",
  "timestamp": "2024-01-01T00:00:00.000Z",
  "connected": true
}
```

## 🔒 Seguridad

### Configuración de Seguridad

- **Helmet**: Headers de seguridad HTTP
- **CORS**: Configuración de CORS
- **Validación**: Validación de entrada
- **Sanitización**: Sanitización de datos

### Mejores Prácticas

1. **Variables de entorno**: Nunca hardcodear credenciales
2. **Validación**: Validar toda la entrada del usuario
3. **Logging**: Registrar eventos importantes
4. **Monitoreo**: Monitorear la aplicación continuamente

## 📚 Recursos Adicionales

- [Documentación de Express.js](https://expressjs.com/)
- [Documentación de pg](https://node-postgres.com/)
- [Documentación de Kubernetes](https://kubernetes.io/docs/)
- [Documentación de PostgreSQL](https://www.postgresql.org/docs/)
