# Dockerfile para aplicación Python Flask con PostgreSQL
FROM python:3.11-alpine

# Instalar dependencias del sistema
RUN apk add --no-cache \
    postgresql-dev \
    gcc \
    musl-dev \
    && rm -rf /var/cache/apk/*

# Crear directorio de trabajo
WORKDIR /app

# Copiar requirements.txt
COPY requirements.txt .

# Instalar dependencias de Python
RUN pip install --no-cache-dir -r requirements.txt

# Copiar código fuente
COPY . .

# Crear usuario no-root
RUN addgroup -g 1001 -S python && \
    adduser -S python -u 1001

# Cambiar propietario de los archivos
RUN chown -R python:python /app
USER python

# Exponer puerto
EXPOSE 5000

# Variables de entorno
ENV FLASK_APP=app.py
ENV FLASK_ENV=production
ENV PORT=5000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import requests; requests.get('http://localhost:5000/health')"

# Comando de inicio
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "4", "--timeout", "120", "app:app"]
