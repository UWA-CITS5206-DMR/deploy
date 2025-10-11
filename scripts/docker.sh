#!/bin/bash

# Docker management functions for DMR system

# Source common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# ============================================================================
# Docker Management Functions
# ============================================================================

# Check if Docker is available and running
check_docker_available() {
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        log_error "Please install Docker: https://docs.docker.com/get-docker/"
        return 1
    fi
    
    if ! docker info &> /dev/null; then
        log_error "Docker daemon is not running"
        log_error "Please start Docker Desktop or docker service"
        return 1
    fi
    
    return 0
}

# Check if a container is running
check_container_running() {
    local container_name=$1
    
    if docker ps --format '{{.Names}}' 2>/dev/null | grep -q "^${container_name}$"; then
        return 0
    else
        return 1
    fi
}

# Check if a container exists (running or stopped)
check_container_exists() {
    local container_name=$1
    
    if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q "^${container_name}$"; then
        return 0
    else
        return 1
    fi
}

# Stop all containers
stop_containers() {
    log_info "Stopping containers..."
    
    if ! docker compose down 2>/dev/null; then
        log_warn "Failed to stop containers gracefully, forcing stop..."
        docker stop dmrserver dmrnginx 2>/dev/null || true
    fi
    log_success "Containers stopped"
}

# Remove all containers
remove_containers() {
    log_info "Removing containers..."
    
    docker compose down -v 2>/dev/null || true
    docker rm -f dmrserver dmrnginx 2>/dev/null || true
    log_success "Containers removed"
}

# Remove Docker images
remove_images() {
    log_info "Removing images..."
    
    # Remove dmr images
    docker images --format '{{.Repository}}:{{.Tag}}' | grep '^dmr-' | xargs -r docker rmi -f 2>/dev/null || true
    # Remove dangling images
    docker image prune -f 2>/dev/null || true
    log_success "Images removed"
}

# Ensure all containers are running
ensure_containers_running() {
    log_info "Checking container status..."
    
    local containers=("dmrserver" "dmrnginx")
    local all_running=true
    
    for container in "${containers[@]}"; do
        if check_container_running "$container"; then
            log_info "✓ Container '$container' is running"
        else
            log_warn "✗ Container '$container' is not running"
            all_running=false
        fi
    done
    
    if [ "$all_running" = false ]; then
        log_info "Starting containers..."
        
        if ! docker compose up -d 2>&1 | tee /tmp/docker-compose-output.log; then
            log_error "Failed to start containers"
            log_error "Check logs: docker compose logs"
            return 1
        fi
        
        # Wait for containers to stabilize
        sleep 3
        
        # Verify containers started successfully
        local any_failed=false
        for container in "${containers[@]}"; do
            if check_container_running "$container"; then
                log_success "✓ Container '$container' started successfully"
            else
                log_error "✗ Container '$container' failed to start"
                log_error "Check logs: docker logs $container"
                any_failed=true
            fi
        done
        
        if [ "$any_failed" = true ]; then
            return 1
        fi
    fi
    
    return 0
}

# Deploy with Docker
deploy_with_docker() {
    local backend_updated=$1
    local frontend_updated=$2
    
    if [ "$backend_updated" -ne 0 ] && [ "$frontend_updated" -ne 0 ]; then
        log_info "No updates to deploy"
        return 1
    fi
    
    if [ "$backend_updated" -eq 0 ]; then
        log_info "Rebuilding backend container..."
        if ! docker compose up -d --build dmrserver 2>&1 | tee /tmp/docker-build-output.log; then
            log_error "Docker compose build failed"
            log_error "Check logs above or in: /tmp/docker-build-output.log"
            log_error "Try: ./deploy.sh rebuild --force"
            return 2
        fi
        log_success "Backend container rebuilt"
    fi
    
    if [ "$frontend_updated" -eq 0 ]; then
        log_info "Restarting nginx container..."
        if ! docker compose restart dmrnginx; then
            log_error "Failed to restart nginx"
            log_error "Try: docker compose restart dmrnginx"
            return 2
        fi
        log_success "Nginx container restarted"
    fi

    # Ensure all containers are running
    if ! ensure_containers_running; then
        log_error "Failed to ensure containers are running"
        return 2
    fi
    
    return 0
}
