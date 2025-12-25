#!/bin/bash

# Deployment script for Ticket Platform
# This script handles local development builds and Docker Swarm deployment

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
STACK_NAME="ticket_platform"
COMPOSE_FILE="docker-compose.yml"
STACK_FILE="docker-stack.yml"
ENV_FILE=".env"

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is installed
check_docker() {
    log_info "Checking Docker installation..."
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install Docker first."
        exit 1
    fi
    log_info "Docker version: $(docker --version)"
}

# Check if Docker Compose is installed
check_docker_compose() {
    log_info "Checking Docker Compose installation..."
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        log_error "Docker Compose is not installed. Please install Docker Compose first."
        exit 1
    fi
    if command -v docker-compose &> /dev/null; then
        log_info "Docker Compose version: $(docker-compose --version)"
    else
        log_info "Docker Compose version: $(docker compose version)"
    fi
}

# Load environment variables
load_env() {
    if [ -f "$ENV_FILE" ]; then
        log_info "Loading environment variables from $ENV_FILE"
        set -a
        source "$ENV_FILE"
        set +a
    else
        log_warn "Environment file $ENV_FILE not found. Using default values."
    fi
}

# Build images for local development
build_local() {
    log_info "Building Docker images for local development..."
    
    # Build auth-service
    log_info "Building auth-service..."
    docker build -t ticket-platform-auth-service:latest ./auth-service
    
    # Build booking-service
    log_info "Building booking-service..."
    docker build -t ticket-platform-booking-service:latest ./booking-service
    
    # Build payment-service
    log_info "Building payment-service..."
    docker build -t ticket-platform-payment-service:latest ./payment-service
    
    # Build notification-service
    log_info "Building notification-service..."
    docker build -t ticket-platform-notification-service:latest ./notification-service
    
    # Build nginx-proxy
    log_info "Building nginx-proxy..."
    docker build -t ticket-platform-nginx-proxy:latest ./nginx-proxy
    
    log_info "All images built successfully!"
}

# Initialize Docker Swarm
init_swarm() {
    log_info "Checking Docker Swarm status..."
    if docker info | grep -q "Swarm: active"; then
        log_info "Docker Swarm is already initialized"
    else
        log_warn "Docker Swarm is not initialized. Initializing..."
        docker swarm init
        log_info "Docker Swarm initialized successfully"
    fi
}

# Create Docker secrets
create_secrets() {
    log_info "Creating Docker secrets..."
    
    # Check if secrets exist, remove and recreate if needed
    if docker secret ls | grep -q "postgres_user"; then
        log_warn "Secret postgres_user already exists. Removing..."
        docker secret rm postgres_user 2>/dev/null || true
    fi
    echo "${POSTGRES_USER:-ticket_user}" | docker secret create postgres_user -
    log_info "Secret postgres_user created"
    
    if docker secret ls | grep -q "postgres_password"; then
        log_warn "Secret postgres_password already exists. Removing..."
        docker secret rm postgres_password 2>/dev/null || true
    fi
    echo "${POSTGRES_PASSWORD:-ticket_password}" | docker secret create postgres_password -
    log_info "Secret postgres_password created"
    
    if docker secret ls | grep -q "redis_password"; then
        log_warn "Secret redis_password already exists. Removing..."
        docker secret rm redis_password 2>/dev/null || true
    fi
    echo "${REDIS_PASSWORD:-redis_password}" | docker secret create redis_password -
    log_info "Secret redis_password created"
    
    if docker secret ls | grep -q "jwt_secret"; then
        log_warn "Secret jwt_secret already exists. Removing..."
        docker secret rm jwt_secret 2>/dev/null || true
    fi
    echo "${JWT_SECRET:-your-jwt-secret-key-change-in-production}" | docker secret create jwt_secret -
    log_info "Secret jwt_secret created"
    
    log_info "All secrets created successfully!"
}

# Create Docker configs
create_configs() {
    log_info "Creating Docker configs..."
    
    # Create nginx config
    if docker config ls | grep -q "nginx_config"; then
        log_warn "Config nginx_config already exists. Removing..."
        docker config rm nginx_config 2>/dev/null || true
    fi
    docker config create nginx_config ./nginx-proxy/nginx.conf
    log_info "Config nginx_config created"
    
    log_info "All configs created successfully!"
}

# Label nodes for database placement
label_nodes() {
    log_info "Labeling nodes for database placement..."
    
    # Get manager node ID
    MANAGER_NODE=$(docker node ls --filter role=manager -q | head -n 1)
    if [ -z "$MANAGER_NODE" ]; then
        log_error "No manager node found"
        exit 1
    fi
    
    # Label manager node as database node (if not already labeled)
    if ! docker node inspect "$MANAGER_NODE" | grep -q '"role": "database"'; then
        docker node update --label-add role=database "$MANAGER_NODE"
        log_info "Labeled manager node as database node"
    else
        log_info "Manager node already labeled as database node"
    fi
    
    log_info "Node labeling completed!"
}

# Deploy stack
deploy_stack() {
    log_info "Deploying stack $STACK_NAME..."
    
    # Set environment variables for stack file
    export DOCKER_REGISTRY="${DOCKER_REGISTRY:-localhost:5000}"
    export VERSION="${VERSION:-latest}"
    
    docker stack deploy -c "$STACK_FILE" "$STACK_NAME"
    log_info "Stack $STACK_NAME deployed successfully!"
}

# Check deployment status
check_status() {
    log_info "Checking deployment status..."
    echo ""
    docker service ls
    echo ""
    log_info "Service status retrieved!"
}

# Show logs
show_logs() {
    SERVICE_NAME=$1
    if [ -z "$SERVICE_NAME" ]; then
        log_error "Please provide a service name"
        log_info "Usage: $0 logs <service_name>"
        log_info "Available services:"
        docker service ls --format "{{.Name}}" | grep "^${STACK_NAME}_"
        exit 1
    fi
    log_info "Showing logs for ${STACK_NAME}_${SERVICE_NAME}..."
    docker service logs -f "${STACK_NAME}_${SERVICE_NAME}"
}

# Scale service
scale_service() {
    SERVICE_NAME=$1
    REPLICAS=$2
    if [ -z "$SERVICE_NAME" ] || [ -z "$REPLICAS" ]; then
        log_error "Please provide service name and number of replicas"
        log_info "Usage: $0 scale <service_name> <replicas>"
        exit 1
    fi
    log_info "Scaling ${STACK_NAME}_${SERVICE_NAME} to $REPLICAS replicas..."
    docker service scale "${STACK_NAME}_${SERVICE_NAME}=$REPLICAS"
    log_info "Service scaled successfully!"
}

# Rollback service
rollback_service() {
    SERVICE_NAME=$1
    if [ -z "$SERVICE_NAME" ]; then
        log_error "Please provide a service name"
        log_info "Usage: $0 rollback <service_name>"
        exit 1
    fi
    log_warn "Rolling back ${STACK_NAME}_${SERVICE_NAME}..."
    docker service update --rollback "${STACK_NAME}_${SERVICE_NAME}"
    log_info "Service rolled back successfully!"
}

# Main menu
main() {
    case "${1:-all}" in
        check)
            check_docker
            check_docker_compose
            ;;
        build)
            check_docker
            check_docker_compose
            load_env
            build_local
            ;;
        up)
            check_docker
            check_docker_compose
            load_env
            log_info "Starting services with docker-compose..."
            if command -v docker-compose &> /dev/null; then
                docker-compose -f "$COMPOSE_FILE" up -d
            else
                docker compose -f "$COMPOSE_FILE" up -d
            fi
            check_status
            ;;
        down)
            log_info "Stopping services with docker-compose..."
            if command -v docker-compose &> /dev/null; then
                docker-compose -f "$COMPOSE_FILE" down
            else
                docker compose -f "$COMPOSE_FILE" down
            fi
            log_info "Services stopped!"
            ;;
        swarm-init)
            check_docker
            init_swarm
            label_nodes
            ;;
        secrets)
            check_docker
            load_env
            create_secrets
            ;;
        configs)
            check_docker
            create_configs
            ;;
        deploy)
            check_docker
            load_env
            init_swarm
            create_secrets
            create_configs
            label_nodes
            deploy_stack
            sleep 10
            check_status
            log_info "Deployment completed!"
            log_info "Use 'docker service ls' to check service status"
            log_info "Use 'docker service logs <service_name>' to view logs"
            ;;
        status)
            check_status
            ;;
        logs)
            show_logs "$2"
            ;;
        scale)
            scale_service "$2" "$3"
            ;;
        rollback)
            rollback_service "$2"
            ;;
        all)
            check_docker
            check_docker_compose
            load_env
            build_local
            log_info "For local development, run: $0 up"
            log_info "For Swarm deployment, run: $0 deploy"
            ;;
        *)
            echo "Usage: $0 {check|build|up|down|swarm-init|secrets|configs|deploy|status|logs|scale|rollback|all}"
            echo ""
            echo "Commands:"
            echo "  check         - Check Docker and Docker Compose installation"
            echo "  build         - Build all Docker images locally"
            echo "  up            - Start services with docker-compose (local development)"
            echo "  down          - Stop services with docker-compose"
            echo "  swarm-init    - Initialize Docker Swarm and label nodes"
            echo "  secrets       - Create Docker secrets"
            echo "  configs       - Create Docker configs"
            echo "  deploy        - Full deployment to Docker Swarm"
            echo "  status        - Check deployment status"
            echo "  logs <service> - Show logs for a service"
            echo "  scale <service> <replicas> - Scale a service"
            echo "  rollback <service> - Rollback a service"
            echo "  all           - Build all images (default)"
            exit 1
            ;;
    esac
}

# Run main function
main "$@"

