#!/bin/bash

# Script de despliegue de ejemplos para PostgreSQL en AKS
# Este script despliega aplicaciones de ejemplo que se conectan a PostgreSQL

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

# Verificar que PostgreSQL esté funcionando
check_postgresql() {
    log "Verificando que PostgreSQL esté funcionando..."
    
    if ! kubectl get pods -n postgresql -l app.kubernetes.io/name=postgresql --field-selector=status.phase=Running | grep -q postgresql; then
        error "PostgreSQL no está funcionando. Ejecuta primero: ./scripts/deploy.sh"
    fi
    
    success "PostgreSQL está funcionando"
}

# Crear namespace para aplicaciones
create_apps_namespace() {
    log "Creando namespace para aplicaciones..."
    
    kubectl create namespace applications --dry-run=client -o yaml | kubectl apply -f -
    
    success "Namespace 'applications' creado"
}

# Desplegar aplicación Node.js
deploy_nodejs_app() {
    log "Desplegando aplicación Node.js..."
    
    local app_name="nodejs-postgresql-app"
    
    # Crear deployment
    kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  replicas: 2
  selector:
    matchLabels:
      app: $app_name
  template:
    metadata:
      labels:
        app: $app_name
    spec:
      containers:
      - name: nodejs
        image: node:18-alpine
        command: ["/bin/sh"]
        args: ["-c", "npm install pg && node /app/app.js"]
        env:
        - name: POSTGRES_HOST
          value: "postgresql.postgresql.svc.cluster.local"
        - name: POSTGRES_PORT
          value: "5432"
        - name: POSTGRES_DB
          value: "appdb"
        - name: POSTGRES_USER
          value: "postgres"
        - name: POSTGRES_PASSWORD
          value: "postgrespassword"
        - name: NODE_ENV
          value: "production"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
        volumeMounts:
        - name: app-code
          mountPath: /app
      volumes:
      - name: app-code
        configMap:
          name: nodejs-app-code
      restartPolicy: Always
EOF

    # Crear ConfigMap con código de la aplicación
    kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: nodejs-app-code
  namespace: applications
data:
  app.js: |
    const { Client } = require('pg');
    
    const client = new Client({
      host: process.env.POSTGRES_HOST,
      port: process.env.POSTGRES_PORT,
      database: process.env.POSTGRES_DB,
      user: process.env.POSTGRES_USER,
      password: process.env.POSTGRES_PASSWORD,
    });
    
    async function connectAndTest() {
      try {
        await client.connect();
        console.log('Conectado a PostgreSQL exitosamente');
        
        // Crear tabla si no existe
        await client.query(\`
          CREATE TABLE IF NOT EXISTS test_table (
            id SERIAL PRIMARY KEY,
            message TEXT,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
          )
        \`);
        
        // Insertar datos de prueba
        await client.query(
          'INSERT INTO test_table (message) VALUES ($1)',
          ['Mensaje desde Node.js - ' + new Date().toISOString()]
        );
        
        // Consultar datos
        const result = await client.query('SELECT * FROM test_table ORDER BY created_at DESC LIMIT 5');
        console.log('Datos consultados:', result.rows);
        
        await client.end();
        console.log('Conexión cerrada');
        
      } catch (err) {
        console.error('Error:', err);
        process.exit(1);
      }
    }
    
    connectAndTest();
EOF

    # Crear service
    kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  selector:
    app: $app_name
  ports:
  - port: 3000
    targetPort: 3000
  type: ClusterIP
EOF

    success "Aplicación Node.js desplegada"
}

# Desplegar aplicación Python
deploy_python_app() {
    log "Desplegando aplicación Python..."
    
    local app_name="python-postgresql-app"
    
    # Crear deployment
    kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  replicas: 2
  selector:
    matchLabels:
      app: $app_name
  template:
    metadata:
      labels:
        app: $app_name
    spec:
      containers:
      - name: python
        image: python:3.11-alpine
        command: ["/bin/sh"]
        args: ["-c", "pip install psycopg2-binary && python /app/app.py"]
        env:
        - name: POSTGRES_HOST
          value: "postgresql.postgresql.svc.cluster.local"
        - name: POSTGRES_PORT
          value: "5432"
        - name: POSTGRES_DB
          value: "appdb"
        - name: POSTGRES_USER
          value: "postgres"
        - name: POSTGRES_PASSWORD
          value: "postgrespassword"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
        volumeMounts:
        - name: app-code
          mountPath: /app
      volumes:
      - name: app-code
        configMap:
          name: python-app-code
      restartPolicy: Always
EOF

    # Crear ConfigMap con código de la aplicación
    kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: python-app-code
  namespace: applications
data:
  app.py: |
    import psycopg2
    import os
    import sys
    from datetime import datetime
    
    def connect_and_test():
        try:
            # Conectar a PostgreSQL
            conn = psycopg2.connect(
                host=os.environ['POSTGRES_HOST'],
                port=os.environ['POSTGRES_PORT'],
                database=os.environ['POSTGRES_DB'],
                user=os.environ['POSTGRES_USER'],
                password=os.environ['POSTGRES_PASSWORD']
            )
            
            print('Conectado a PostgreSQL exitosamente')
            
            cursor = conn.cursor()
            
            # Crear tabla si no existe
            cursor.execute(\"""
                CREATE TABLE IF NOT EXISTS test_table (
                    id SERIAL PRIMARY KEY,
                    message TEXT,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
            \""")
            
            # Insertar datos de prueba
            cursor.execute(
                "INSERT INTO test_table (message) VALUES (%s)",
                (f'Mensaje desde Python - {datetime.now()}',)
            )
            
            # Consultar datos
            cursor.execute("SELECT * FROM test_table ORDER BY created_at DESC LIMIT 5")
            rows = cursor.fetchall()
            print('Datos consultados:', rows)
            
            conn.commit()
            cursor.close()
            conn.close()
            
            print('Conexión cerrada')
            
        except Exception as e:
            print(f'Error: {e}')
            sys.exit(1)
    
    if __name__ == '__main__':
        connect_and_test()
EOF

    # Crear service
    kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  selector:
    app: $app_name
  ports:
  - port: 8000
    targetPort: 8000
  type: ClusterIP
EOF

    success "Aplicación Python desplegada"
}

# Desplegar aplicación Java
deploy_java_app() {
    log "Desplegando aplicación Java..."
    
    local app_name="java-postgresql-app"
    
    # Crear deployment
    kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  replicas: 2
  selector:
    matchLabels:
      app: $app_name
  template:
    metadata:
      labels:
        app: $app_name
    spec:
      containers:
      - name: java
        image: openjdk:17-alpine
        command: ["/bin/sh"]
        args: ["-c", "javac /app/App.java && java -cp /app:/app/lib/* App"]
        env:
        - name: POSTGRES_HOST
          value: "postgresql.postgresql.svc.cluster.local"
        - name: POSTGRES_PORT
          value: "5432"
        - name: POSTGRES_DB
          value: "appdb"
        - name: POSTGRES_USER
          value: "postgres"
        - name: POSTGRES_PASSWORD
          value: "postgrespassword"
        resources:
          requests:
            memory: "256Mi"
            cpu: "200m"
          limits:
            memory: "512Mi"
            cpu: "400m"
        volumeMounts:
        - name: app-code
          mountPath: /app
        - name: lib
          mountPath: /app/lib
      volumes:
      - name: app-code
        configMap:
          name: java-app-code
      - name: lib
        emptyDir: {}
      restartPolicy: Always
EOF

    # Crear ConfigMap con código de la aplicación
    kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: java-app-code
  namespace: applications
data:
  App.java: |
    import java.sql.*;
    import java.time.LocalDateTime;
    
    public class App {
        public static void main(String[] args) {
            String url = String.format("jdbc:postgresql://%s:%s/%s",
                System.getenv("POSTGRES_HOST"),
                System.getenv("POSTGRES_PORT"),
                System.getenv("POSTGRES_DB"));
            
            String user = System.getenv("POSTGRES_USER");
            String password = System.getenv("POSTGRES_PASSWORD");
            
            try (Connection conn = DriverManager.getConnection(url, user, password)) {
                System.out.println("Conectado a PostgreSQL exitosamente");
                
                // Crear tabla si no existe
                try (Statement stmt = conn.createStatement()) {
                    stmt.execute("""
                        CREATE TABLE IF NOT EXISTS test_table (
                            id SERIAL PRIMARY KEY,
                            message TEXT,
                            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                        )
                    """);
                    
                    // Insertar datos de prueba
                    try (PreparedStatement pstmt = conn.prepareStatement(
                            "INSERT INTO test_table (message) VALUES (?)")) {
                        pstmt.setString(1, "Mensaje desde Java - " + LocalDateTime.now());
                        pstmt.executeUpdate();
                    }
                    
                    // Consultar datos
                    try (ResultSet rs = stmt.executeQuery(
                            "SELECT * FROM test_table ORDER BY created_at DESC LIMIT 5")) {
                        System.out.println("Datos consultados:");
                        while (rs.next()) {
                            System.out.printf("ID: %d, Mensaje: %s, Creado: %s%n",
                                rs.getInt("id"),
                                rs.getString("message"),
                                rs.getTimestamp("created_at"));
                        }
                    }
                }
                
                System.out.println("Conexión cerrada");
                
            } catch (SQLException e) {
                System.err.println("Error: " + e.getMessage());
                System.exit(1);
            }
        }
    }
EOF

    # Crear service
    kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  selector:
    app: $app_name
  ports:
  - port: 8080
    targetPort: 8080
  type: ClusterIP
EOF

    success "Aplicación Java desplegada"
}

# Desplegar aplicación Go
deploy_go_app() {
    log "Desplegando aplicación Go..."
    
    local app_name="go-postgresql-app"
    
    # Crear deployment
    kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  replicas: 2
  selector:
    matchLabels:
      app: $app_name
  template:
    metadata:
      labels:
        app: $app_name
    spec:
      containers:
      - name: go
        image: golang:1.21-alpine
        command: ["/bin/sh"]
        args: ["-c", "go mod init app && go get github.com/lib/pq && go run /app/main.go"]
        env:
        - name: POSTGRES_HOST
          value: "postgresql.postgresql.svc.cluster.local"
        - name: POSTGRES_PORT
          value: "5432"
        - name: POSTGRES_DB
          value: "appdb"
        - name: POSTGRES_USER
          value: "postgres"
        - name: POSTGRES_PASSWORD
          value: "postgrespassword"
        resources:
          requests:
            memory: "128Mi"
            cpu: "100m"
          limits:
            memory: "256Mi"
            cpu: "200m"
        volumeMounts:
        - name: app-code
          mountPath: /app
      volumes:
      - name: app-code
        configMap:
          name: go-app-code
      restartPolicy: Always
EOF

    # Crear ConfigMap con código de la aplicación
    kubectl apply -f - <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: go-app-code
  namespace: applications
data:
  main.go: |
    package main
    
    import (
        "database/sql"
        "fmt"
        "log"
        "os"
        "time"
        
        _ "github.com/lib/pq"
    )
    
    func main() {
        // Construir cadena de conexión
        connStr := fmt.Sprintf("host=%s port=%s user=%s password=%s dbname=%s sslmode=disable",
            os.Getenv("POSTGRES_HOST"),
            os.Getenv("POSTGRES_PORT"),
            os.Getenv("POSTGRES_USER"),
            os.Getenv("POSTGRES_PASSWORD"),
            os.Getenv("POSTGRES_DB"))
        
        // Conectar a PostgreSQL
        db, err := sql.Open("postgres", connStr)
        if err != nil {
            log.Fatal("Error conectando a la base de datos:", err)
        }
        defer db.Close()
        
        // Verificar conexión
        if err := db.Ping(); err != nil {
            log.Fatal("Error haciendo ping a la base de datos:", err)
        }
        
        fmt.Println("Conectado a PostgreSQL exitosamente")
        
        // Crear tabla si no existe
        _, err = db.Exec(\`
            CREATE TABLE IF NOT EXISTS test_table (
                id SERIAL PRIMARY KEY,
                message TEXT,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        \`)
        if err != nil {
            log.Fatal("Error creando tabla:", err)
        }
        
        // Insertar datos de prueba
        _, err = db.Exec("INSERT INTO test_table (message) VALUES ($1)",
            fmt.Sprintf("Mensaje desde Go - %s", time.Now().Format(time.RFC3339)))
        if err != nil {
            log.Fatal("Error insertando datos:", err)
        }
        
        // Consultar datos
        rows, err := db.Query("SELECT * FROM test_table ORDER BY created_at DESC LIMIT 5")
        if err != nil {
            log.Fatal("Error consultando datos:", err)
        }
        defer rows.Close()
        
        fmt.Println("Datos consultados:")
        for rows.Next() {
            var id int
            var message string
            var createdAt time.Time
            
            if err := rows.Scan(&id, &message, &createdAt); err != nil {
                log.Fatal("Error escaneando fila:", err)
            }
            
            fmt.Printf("ID: %d, Mensaje: %s, Creado: %s\\n", id, message, createdAt)
        }
        
        if err := rows.Err(); err != nil {
            log.Fatal("Error iterando filas:", err)
        }
        
        fmt.Println("Conexión cerrada")
    }
EOF

    # Crear service
    kubectl apply -f - <<EOF
apiVersion: v1
kind: Service
metadata:
  name: $app_name
  namespace: applications
  labels:
    app: $app_name
spec:
  selector:
    app: $app_name
  ports:
  - port: 8080
    targetPort: 8080
  type: ClusterIP
EOF

    success "Aplicación Go desplegada"
}

# Verificar despliegue de aplicaciones
verify_apps() {
    log "Verificando despliegue de aplicaciones..."
    
    # Verificar pods
    kubectl get pods -n applications
    
    # Verificar servicios
    kubectl get svc -n applications
    
    # Verificar logs de las aplicaciones
    log "Verificando logs de las aplicaciones..."
    
    for app in nodejs-postgresql-app python-postgresql-app java-postgresql-app go-postgresql-app; do
        if kubectl get deployment -n applications $app &> /dev/null; then
            log "Logs de $app:"
            kubectl logs -n applications -l app=$app --tail=10
            echo ""
        fi
    done
    
    success "Aplicaciones verificadas"
}

# Mostrar información de conexión
show_connection_info() {
    log "Información de conexión a las aplicaciones:"
    
    echo ""
    echo "=========================================="
    echo "APLICACIONES DESPLEGADAS"
    echo "=========================================="
    echo "Namespace: applications"
    echo ""
    echo "Aplicaciones disponibles:"
    echo "- Node.js: nodejs-postgresql-app"
    echo "- Python: python-postgresql-app"
    echo "- Java: java-postgresql-app"
    echo "- Go: go-postgresql-app"
    echo ""
    echo "Para ver logs de una aplicación:"
    echo "kubectl logs -n applications -l app=nodejs-postgresql-app"
    echo "kubectl logs -n applications -l app=python-postgresql-app"
    echo "kubectl logs -n applications -l app=java-postgresql-app"
    echo "kubectl logs -n applications -l app=go-postgresql-app"
    echo ""
    echo "Para ejecutar una aplicación manualmente:"
    echo "kubectl run -n applications --rm -it --image=node:18-alpine --restart=Never nodejs-test -- sh"
    echo "kubectl run -n applications --rm -it --image=python:3.11-alpine --restart=Never python-test -- sh"
    echo "kubectl run -n applications --rm -it --image=openjdk:17-alpine --restart=Never java-test -- sh"
    echo "kubectl run -n applications --rm -it --image=golang:1.21-alpine --restart=Never go-test -- sh"
    echo "=========================================="
}

# Función principal
main() {
    local apps_to_deploy=${1:-"all"}
    
    log "Iniciando despliegue de aplicaciones de ejemplo para PostgreSQL..."
    
    check_postgresql
    create_apps_namespace
    
    case $apps_to_deploy in
        "nodejs"|"all")
            deploy_nodejs_app
            ;;
    esac
    
    case $apps_to_deploy in
        "python"|"all")
            deploy_python_app
            ;;
    esac
    
    case $apps_to_deploy in
        "java"|"all")
            deploy_java_app
            ;;
    esac
    
    case $apps_to_deploy in
        "go"|"all")
            deploy_go_app
            ;;
    esac
    
    verify_apps
    show_connection_info
    
    success "Aplicaciones de ejemplo desplegadas exitosamente!"
    log "Puedes verificar el estado con: kubectl get all -n applications"
}

# Ejecutar función principal
main "$@"