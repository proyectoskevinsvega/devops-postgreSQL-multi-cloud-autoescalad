#!/bin/bash

# Script de instalación de prerequisitos para PostgreSQL en AKS
# Este script instala todas las herramientas necesarias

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

# Detectar sistema operativo
detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
        if [ -f /etc/debian_version ]; then
            DISTRO="debian"
        elif [ -f /etc/redhat-release ]; then
            DISTRO="redhat"
        else
            DISTRO="unknown"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        DISTRO="macos"
    else
        OS="unknown"
        DISTRO="unknown"
    fi
    
    log "Sistema operativo detectado: $OS ($DISTRO)"
}

# Instalar Azure CLI
install_azure_cli() {
    log "Instalando Azure CLI..."
    
    if command -v az &> /dev/null; then
        success "Azure CLI ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        if [ "$DISTRO" = "debian" ]; then
            # Ubuntu/Debian
            curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
        elif [ "$DISTRO" = "redhat" ]; then
            # RHEL/CentOS/Fedora
            sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
            sudo dnf install -y https://packages.microsoft.com/config/rhel/8/packages-microsoft-prod.rpm
            sudo dnf install -y azure-cli
        else
            error "Distribución de Linux no soportada"
        fi
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install azure-cli
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "Azure CLI instalado correctamente"
}

# Instalar kubectl
install_kubectl() {
    log "Instalando kubectl..."
    
    if command -v kubectl &> /dev/null; then
        success "kubectl ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        # Linux
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
        chmod +x kubectl
        sudo mv kubectl /usr/local/bin/
    elif [ "$OS" = "macos" ]; then
        # macOS
        curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/darwin/amd64/kubectl"
        chmod +x kubectl
        sudo mv kubectl /usr/local/bin/
    else
        error "Sistema operativo no soportado"
    fi
    
    success "kubectl instalado correctamente"
}

# Instalar Helm
install_helm() {
    log "Instalando Helm..."
    
    if command -v helm &> /dev/null; then
        success "Helm ya está instalado"
        return
    fi
    
    # Instalar Helm
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    
    success "Helm instalado correctamente"
}

# Instalar Terraform
install_terraform() {
    log "Instalando Terraform..."
    
    if command -v terraform &> /dev/null; then
        success "Terraform ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        # Linux
        wget -O- https://apt.releases.hashicorp.com/gpg | gpg --dearmor | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg
        echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
        sudo apt update && sudo apt install terraform
    elif [ "$OS" = "macos" ]; then
        # macOS
        if command -v brew &> /dev/null; then
            brew tap hashicorp/tap
            brew install hashicorp/tap/terraform
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "Terraform instalado correctamente"
}

# Instalar jq
install_jq() {
    log "Instalando jq..."
    
    if command -v jq &> /dev/null; then
        success "jq ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        if [ "$DISTRO" = "debian" ]; then
            sudo apt-get update && sudo apt-get install -y jq
        elif [ "$DISTRO" = "redhat" ]; then
            sudo dnf install -y jq
        else
            error "Distribución de Linux no soportada"
        fi
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install jq
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "jq instalado correctamente"
}

# Instalar Docker (opcional)
install_docker() {
    log "Instalando Docker..."
    
    if command -v docker &> /dev/null; then
        success "Docker ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        if [ "$DISTRO" = "debian" ]; then
            # Ubuntu/Debian
            sudo apt-get update
            sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
            echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
            sudo apt-get update
            sudo apt-get install -y docker-ce docker-ce-cli containerd.io
            sudo usermod -aG docker $USER
        elif [ "$DISTRO" = "redhat" ]; then
            # RHEL/CentOS/Fedora
            sudo dnf install -y docker
            sudo systemctl start docker
            sudo systemctl enable docker
            sudo usermod -aG docker $USER
        else
            error "Distribución de Linux no soportada"
        fi
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install --cask docker
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "Docker instalado correctamente"
    warning "Reinicia tu sesión para que los cambios de grupo de Docker tomen efecto"
}

# Instalar Git
install_git() {
    log "Verificando Git..."
    
    if command -v git &> /dev/null; then
        success "Git ya está instalado"
        return
    fi
    
    if [ "$OS" = "linux" ]; then
        if [ "$DISTRO" = "debian" ]; then
            sudo apt-get update && sudo apt-get install -y git
        elif [ "$DISTRO" = "redhat" ]; then
            sudo dnf install -y git
        else
            error "Distribución de Linux no soportada"
        fi
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install git
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "Git instalado correctamente"
}

# Instalar curl y wget
install_basic_tools() {
    log "Instalando herramientas básicas..."
    
    if [ "$OS" = "linux" ]; then
        if [ "$DISTRO" = "debian" ]; then
            sudo apt-get update && sudo apt-get install -y curl wget unzip
        elif [ "$DISTRO" = "redhat" ]; then
            sudo dnf install -y curl wget unzip
        else
            error "Distribución de Linux no soportada"
        fi
    elif [ "$OS" = "macos" ]; then
        if command -v brew &> /dev/null; then
            brew install curl wget
        else
            error "Homebrew no está instalado. Instálalo primero: https://brew.sh/"
        fi
    else
        error "Sistema operativo no soportado"
    fi
    
    success "Herramientas básicas instaladas correctamente"
}

# Verificar instalaciones
verify_installations() {
    log "Verificando instalaciones..."
    
    local tools=("az" "kubectl" "helm" "terraform" "jq" "git" "curl" "wget")
    
    for tool in "${tools[@]}"; do
        if command -v $tool &> /dev/null; then
            success "$tool está instalado"
        else
            error "$tool no está instalado"
        fi
    done
}

# Mostrar información de versiones
show_versions() {
    log "Información de versiones:"
    
    echo ""
    echo "=========================================="
    echo "VERSIONES INSTALADAS"
    echo "=========================================="
    
    if command -v az &> /dev/null; then
        echo "Azure CLI: $(az version --query '"azure-cli"' -o tsv)"
    fi
    
    if command -v kubectl &> /dev/null; then
        echo "kubectl: $(kubectl version --client -o json | jq -r '.clientVersion.gitVersion')"
    fi
    
    if command -v helm &> /dev/null; then
        echo "Helm: $(helm version --short)"
    fi
    
    if command -v terraform &> /dev/null; then
        echo "Terraform: $(terraform version -json | jq -r '.terraform_version')"
    fi
    
    if command -v jq &> /dev/null; then
        echo "jq: $(jq --version)"
    fi
    
    if command -v git &> /dev/null; then
        echo "Git: $(git --version)"
    fi
    
    if command -v docker &> /dev/null; then
        echo "Docker: $(docker --version)"
    fi
    
    echo "=========================================="
    echo ""
}

# Función principal
main() {
    log "Iniciando instalación de prerequisitos para PostgreSQL en AKS..."
    
    detect_os
    install_basic_tools
    install_git
    install_azure_cli
    install_kubectl
    install_helm
    install_terraform
    install_jq
    install_docker
    verify_installations
    show_versions
    
    success "Todos los prerequisitos han sido instalados correctamente!"
    log "Ahora puedes ejecutar: ./scripts/setup-azure.sh"
}

# Ejecutar función principal
main "$@"
