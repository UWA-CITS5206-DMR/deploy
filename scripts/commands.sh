#!/bin/bash

# Command implementations for DMR deployment script

# Source all required modules
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
source "$SCRIPT_DIR/backend.sh"
source "$SCRIPT_DIR/frontend.sh"
source "$SCRIPT_DIR/docker.sh"

# ============================================================================
# Command Functions
# ============================================================================

# Update command - check for updates and deploy if available
cmd_update() {
    log_info "=== Checking for Updates ==="
    
    # Check environment file first
    if ! check_env_file; then
        exit 1
    fi
    
    if ! check_docker_available; then
        exit 1
    fi
    
    local backend_updated=0
    check_backend_updates && backend_updated=0 || backend_updated=$?
    
    local frontend_updated=0
    check_frontend_updates && frontend_updated=0 || frontend_updated=$?
    
    if [ "$backend_updated" -eq 2 ] || [ "$frontend_updated" -eq 2 ]; then
        log_error "Update check failed"
        exit 1
    fi
    
    if [ "$backend_updated" -ne 0 ] && [ "$frontend_updated" -ne 0 ]; then
        log_info "=== No updates available ==="
        
        # Even if no updates, ensure containers are running
        if ! ensure_containers_running; then
            log_error "Failed to ensure containers are running"
            exit 1
        fi
        
        log_success "=== All systems up to date ==="
        exit 0
    fi
    
    local deploy_result=0
    deploy_with_docker "$backend_updated" "$frontend_updated" && deploy_result=0 || deploy_result=$?
    
    if [ "$deploy_result" -eq 2 ]; then
        log_error "Deployment failed"
        exit 1
    fi
    
    if [ "$deploy_result" -eq 1 ]; then
        exit 0
    fi
    
    if [ "$backend_updated" -eq 0 ]; then
        if ! run_backend_migrations; then
            log_error "Migrations failed"
            exit 1
        fi
        log_success "=== Backend deployed successfully ==="
    else
        log_success "=== Frontend deployed successfully ==="
    fi
    
    # Check if data directory needs initialization
    if ! check_data_directory; then
        log_info "Data directory incomplete, running migrations..."
        if ! run_backend_migrations; then
            log_error "Migrations failed"
            exit 1
        fi
    fi
    
    # Final verification that all containers are running
    if ! ensure_containers_running; then
        log_error "Container verification failed"
        exit 1
    fi
    
    log_success "=== Deployment completed successfully ==="
}

# Build command - force rebuild without checking for updates
cmd_build() {
    log_info "=== Force Building ==="
    
    # Check environment file first
    if ! check_env_file; then
        exit 1
    fi
    
    if ! check_docker_available; then
        exit 1
    fi
    
    log_info "Forcing rebuild of all components..."
    
    # Force update backend (even if up to date)
    force_rebuild_backend
    local backend_updated=0
    
    # Force update frontend
    force_rebuild_frontend
    local frontend_updated=$?
    
    if [ "$frontend_updated" -eq 2 ]; then
        log_error "Frontend rebuild failed"
        exit 1
    fi
    
    # Deploy with Docker
    log_info "Rebuilding Docker containers..."
    if ! docker compose up -d --build; then
        log_error "Docker rebuild failed"
        exit 1
    fi
    
    # Run migrations
    if ! run_backend_migrations; then
        log_error "Migrations failed"
        exit 1
    fi
    
    if ! ensure_containers_running; then
        log_error "Container verification failed"
        exit 1
    fi
    
    log_success "=== Force build completed successfully ==="
}

# Rebuild command - clean rebuild (removes containers and images)
cmd_rebuild() {
    log_info "=== Clean Rebuild ==="
    
    # Check environment file first
    if ! check_env_file; then
        exit 1
    fi
    
    if ! check_docker_available; then
        exit 1
    fi
    
    if ! confirm "This will stop and remove all containers and images. Continue?"; then
        log_info "Rebuild cancelled"
        exit 0
    fi
    
    log_info "Performing clean rebuild..."
    
    # Stop and remove containers
    stop_containers
    remove_containers
    remove_images
    
    # Rebuild everything
    log_info "Building fresh containers..."
    if ! docker compose up -d --build; then
        log_error "Docker rebuild failed"
        log_error "Try manually: docker compose up -d --build"
        exit 1
    fi
    
    # Wait for containers to start
    sleep 5
    
    # Run migrations
    if ! run_backend_migrations; then
        log_error "Migrations failed"
        exit 1
    fi
    
    if ! ensure_containers_running; then
        log_error "Container verification failed"
        exit 1
    fi
    
    log_success "=== Clean rebuild completed successfully ==="
}

# Status command - show current deployment status
cmd_status() {
    log_info "=== Deployment Status ==="
    echo
    
    # Backend status
    echo "Backend:"
    local backend_version=$(get_backend_version)
    echo "  Version: $backend_version"
    if [ -d "$BACKEND_DIR" ]; then
        echo "  Location: $BACKEND_DIR"
    else
        echo "  Status: Not installed"
    fi
    echo
    
    # Frontend status
    echo "Frontend:"
    local frontend_version=$(get_frontend_version)
    echo "  Version: $frontend_version"
    if [ -f "$FRONTEND_VERSION_FILE" ]; then
        echo "  Location: $FRONTEND_DIR"
    else
        echo "  Status: Not installed"
    fi
    echo
    
    # Docker status
    echo "Docker Containers:"
    if check_docker_available; then
        local containers=("dmrserver" "dmrnginx")
        for container in "${containers[@]}"; do
            if check_container_running "$container"; then
                echo "  ✓ $container: Running"
            elif check_container_exists "$container"; then
                echo "  ✗ $container: Stopped"
            else
                echo "  ✗ $container: Not created"
            fi
        done
    else
        echo "  Docker is not available"
    fi
    echo
    
    # Data directory status
    if [ -d "$BACKEND_DIR/data" ]; then
        echo "Data Directory:"
        if [ -f "$BACKEND_DIR/data/db.sqlite3" ]; then
            local db_size=$(du -h "$BACKEND_DIR/data/db.sqlite3" | cut -f1)
            echo "  ✓ Database: $db_size"
        else
            echo "  ✗ Database: Not found"
        fi
        
        if [ -d "$BACKEND_DIR/data/static" ] && [ "$(ls -A "$BACKEND_DIR/data/static" 2>/dev/null)" ]; then
            echo "  ✓ Static files: Present"
        else
            echo "  ✗ Static files: Missing"
        fi
    fi
    echo
}
