# Ansible Role: Odoo

An Ansible role to install and configure Odoo, an open-source ERP platform.

## Author Information

- Author: Alexis Yushin
- Company: Apexive (https://apexive.com)

## Requirements

This role requires Ansible 2.1 or higher. It supports Debian, Ubuntu, ArchLinux, and Enterprise Linux (EL) distributions.

### System Requirements
- **Ansible 2.1+**
- **Docker** and **Docker Compose**
- **4GB+ RAM** (8GB+ recommended for production)
- **20GB+ disk space** for persistent volumes
- **2+ CPU cores** (4+ recommended for production)

### Required Services
- **PostgreSQL 15+** database (PostgreSQL 13+ minimum required for Odoo 19)
- **Traefik reverse proxy** (for SSL termination and load balancing)
- **Redis** (optional, but recommended for session storage)

### Network Requirements
- **traefik_network**: External network for HTTPS access
- **postgres_network**: Internal network for database communication
- **redis_network**: Internal network for cache communication

### Deployment Options

#### Option 1: Individual Containers (Ansible Role)
- Use this when you want full Ansible control
- Each service managed individually
- Ideal for complex configurations

#### Option 2: Docker Compose Stack
- Use this for simplified deployment
- All services managed as single stack
- Ideal for standard production setups

#### Option 3: Hybrid Approach
- Use Ansible for Odoo configuration
- Use Docker Compose for supporting services
- Best of both worlds

## Production Deployment

### Prerequisites
- **Docker** and **Docker Compose** installed
- **Traefik** reverse proxy running with `traefik_network` created
- **PostgreSQL 15+** with `postgres_network` accessible
- **Redis** (optional) with `redis_network` accessible

### Production Playbook Example
```bash
# Deploy production Odoo 19
ansible-playbook -i inventory playbook-production.yml --ask-vault-pass

# With specific tags
ansible-playbook -i inventory playbook-production.yml --tags=install-odoo --ask-vault-pass
```

### Production Network Setup
```bash
# Create Traefik network (if not exists)
docker network create traefik_network

# Create internal networks
docker network create --internal postgres_network
docker network create --internal redis_network
```

### SSL/TLS Configuration
- Uses **Let's Encrypt** certificates by default
- Automatic certificate management via Traefik
- HSTS enabled with preload
- Secure headers for production

### Security Features
- **IP Whitelisting**: Admin access restricted to specified ranges
- **CORS Protection**: Configurable origins for API access
- **Security Headers**: CSP, XSS protection, frame options
- **Internal Networks**: Database and cache on isolated networks

## Docker Compose Deployment

### Quick Start (Docker Compose)
```bash
# 1. Clone repository
git clone https://github.com/P3X-118/odoo-compose.git
cd odoo-compose

# 2. Configure environment
cp .env.example .env
# Edit .env with your passwords and domain

# 3. Deploy complete stack
ansible-playbook -i inventory playbook-docker-stack.yml --ask-vault-pass
```

### Docker Stack Architecture
```
┌─────────────────────────────────────────────────────────────┐
│                traefik_network (External)              │
│  ┌──────────────────────────────────────────────────┐    │
│  │              Odoo 19 Container             │    │
│  │  ┌─────────────┬────────────────────────┐ │    │
│  │  │ PostgreSQL  │       Redis         │ │    │
│  │  │ Container   │      Container      │ │    │
│  │  │             │                   │ │    │
│  │  └─────────────┴────────────────────────┘ │    │
│  └──────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

### Docker Services Included
- **PostgreSQL 15**: Optimized for Odoo 19 with persistent data
- **Redis 7**: Session storage with persistence and optimization
- **Odoo 19**: Application with all production optimizations
- **Traefik Integration**: SSL termination and load balancing

### Docker Network Configuration
```yaml
networks:
  postgres_network:    # Internal, database-only access
  redis_network:        # Internal, cache-only access  
  traefik_network:      # External, HTTPS routing
```

### Persistent Data Volumes
```yaml
volumes:
  postgres_data:       # Database storage
  redis_data:          # Cache storage
  odoo_data:          # Application files
  odoo_config:         # Configuration files
  odoo_addons:         # Extra addons
  odoo_custom_modules:  # Custom modules
  backups:             # Backup directory
```

## Role Variables

Here are some of the most important variables. For a full list, please check the `defaults/main.yml` file.

```yaml
odoo_enabled: true
odoo_identifier: odoo
odoo_version: "19.0"

odoo_routers:
  - hostname: www.example.com
    dbfilter: odoo-example
  - hostname: www.company.com
    dbfilter: odoo-company

odoo_admin_password: "your_secure_admin_password"

# Database configuration
odoo_database_hostname: "postgres_hostname"
odoo_database_port: 5432
odoo_database_name: odoo
odoo_database_username: "odoo_user"
odoo_database_password: "your_secure_db_password"

# Redis configuration (optional)
odoo_redis_hostname: "redis_hostname"
odoo_redis_port: 6379
odoo_redis_database: 11
odoo_redis_password: "your_secure_redis_password"

# Traefik integration
odoo_container_labels_traefik_enabled: true
odoo_container_labels_traefik_docker_network: "traefik_network"
odoo_container_labels_traefik_tls_certResolver: "{{ odoo_ssl_cert_resolver | default('letsencrypt') }}"

odoo_cors_allow_origin: https://app.example.com

# Production environment configuration
odoo_environment: "production"
odoo_ssl_cert_resolver: "letsencrypt"

# Additional networks
odoo_container_additional_networks:
  - "traefik_network"
  - "postgres_network"
  - "redis_network"

# Production security settings
odoo_admin_ip_range: "192.168.1.0/24"
odoo_cors_origins: "https://app.example.com"
```
