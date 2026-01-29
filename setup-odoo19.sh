#!/bin/bash

# ===============================================================
# Odoo 19 Production Stack Setup Script
# ===============================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SETUP_DIR="/opt/odoo"
BACKUP_DIR="${SETUP_DIR}/backups"
COMPOSE_FILE="${SETUP_DIR}/docker-compose.yml"
ENV_FILE="${SETUP_DIR}/.env"

# ===============================================================
# Functions
# ===============================================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_requirements() {
    log_info "Checking system requirements..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose is not installed. Please install Docker Compose first."
        exit 1
    fi
    
    # Check disk space
    AVAILABLE_SPACE=$(df / | awk 'NR==2 {print $4}')
    if [ "$AVAILABLE_SPACE" -lt 20971520 ]; then # 20GB in KB
        log_warning "Low disk space. Minimum 20GB recommended."
    fi
    
    log_success "System requirements check passed"
}

create_directories() {
    log_info "Creating directory structure..."
    
    sudo mkdir -p "${SETUP_DIR}" "${BACKUP_DIR}" "${SETUP_DIR}"/{data,config,addons,custom_modules}
    sudo chown -R "$USER":"$USER" "${SETUP_DIR}"
    sudo chmod -R 755 "${SETUP_DIR}"
    
    log_success "Directory structure created"
}

setup_networks() {
    log_info "Creating Docker networks..."
    
    # Create internal networks
    sudo docker network create postgres_network --driver bridge --internal 2>/dev/null || log_warning "postgres_network already exists"
    sudo docker network create redis_network --driver bridge --internal 2>/dev/null || log_warning "redis_network already exists"
    
    log_success "Internal networks created"
    log_info "Make sure traefik_network exists for external access"
}

deploy_stack() {
    log_info "Deploying Odoo 19 Docker stack..."
    
    cd "${SETUP_DIR}"
    
    # Copy configuration files
    cp docker-compose.yml "${COMPOSE_FILE}"
    cp .env.example "${ENV_FILE}"
    
    log_warning "Please edit ${ENV_FILE} with your configuration before continuing!"
    log_info "Press Enter to continue (make sure .env is configured)..."
    read -r
    
    # Start the stack
    sudo docker-compose up -d
    
    log_success "Docker stack deployed"
}

wait_for_services() {
    log_info "Waiting for services to be ready..."
    
    # Wait for PostgreSQL
    log_info "Waiting for PostgreSQL..."
    timeout 120 bash -c 'until nc -z localhost 5432; do sleep 2; done'
    
    # Wait for Redis  
    log_info "Waiting for Redis..."
    timeout 60 bash -c 'until nc -z localhost 6379; do sleep 2; done'
    
    # Wait for Odoo
    log_info "Waiting for Odoo..."
    timeout 300 bash -c 'until curl -f http://localhost:8069/web >/dev/null 2>&1; do sleep 5; done'
    
    log_success "All services are ready"
}

show_status() {
    log_info "Service status:"
    cd "${SETUP_DIR}"
    sudo docker-compose ps
    
    echo ""
    log_info "Access URLs (update .env with your domain):"
    echo "  Odoo: https://your-domain.com"
    echo "  Database: https://your-domain.com/web/database"
    
    echo ""
    log_info "Management commands:"
    echo "  View logs: cd ${SETUP_DIR} && docker-compose logs -f"
    echo "  Stop stack: cd ${SETUP_DIR} && docker-compose down"
    echo "  Restart: cd ${SETUP_DIR} && docker-compose restart"
}

# ===============================================================
# Main Execution
# ===============================================================

main() {
    log_info "Starting Odoo 19 production setup..."
    
    check_requirements
    create_directories
    setup_networks
    deploy_stack
    wait_for_services
    show_status
    
    log_success "🎉 Odoo 19 production setup completed!"
    log_info "Next steps:"
    echo "  1. Edit ${ENV_FILE} with your configuration"
    echo "  2. Update your domain in .env"
    echo "  3. Configure SSL certificates"
    echo "  4. Access Odoo at your configured domain"
}

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   log_error "Please run this script as a regular user (not root)."
   exit 1
fi

# Run main function
main "$@"