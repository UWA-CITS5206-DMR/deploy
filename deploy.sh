#!/bin/bash

set -e  # Exit on error

# ============================================================================
# Configuration
# ============================================================================
WORK_DIR=$(cd "$(dirname "$0")" && pwd)
BACKEND_REPO_URL="https://github.com/UWA-CITS5206-DMR/dmrserver"
FRONTEND_REPO_URL="https://github.com/UWA-CITS5206-DMR/react-ui"
BACKEND_DIR="$WORK_DIR/dmrserver"
FRONTEND_DIR="$WORK_DIR/react/public"
FRONTEND_VERSION_FILE="$FRONTEND_DIR/.version"

# ============================================================================
# Helper Functions
# ============================================================================

# Print colored messages
log_info() {
    echo -e "\033[0;32m[INFO]\033[0m $1"
}

log_warn() {
    echo -e "\033[1;33m[WARN]\033[0m $1"
}

log_error() {
    echo -e "\033[0;31m[ERROR]\033[0m $1"
}

# ============================================================================
# Backend Deployment Functions
# ============================================================================

check_backend_updates() {
    log_info "Checking backend for updates..."
    
    if [ ! -d "$BACKEND_DIR" ]; then
        log_info "Backend directory not found. Cloning repository..."
        clone_backend
        return 0
    fi
    
    cd "$BACKEND_DIR" || return 2
    
    local current_commit
    local current_branch
    current_commit=$(git rev-parse HEAD)
    current_branch=$(git rev-parse --abbrev-ref HEAD)
    log_info "Current backend: $current_branch@${current_commit:0:8}"
    
    if ! git fetch origin "$current_branch" 2>/dev/null; then
        log_warn "Failed to fetch from remote"
        cd "$WORK_DIR"
        return 0
    fi
    
    local remote_commit
    remote_commit=$(git rev-parse "origin/$current_branch")
    
    if [ "$current_commit" = "$remote_commit" ]; then
        log_info "Backend is up to date"
        cd "$WORK_DIR"
        return 1
    fi
    
    local behind_count
    behind_count=$(git rev-list --count "HEAD..origin/$current_branch")
    
    log_info "Backend is $behind_count commit(s) behind. Pulling changes..."
    git pull origin "$current_branch"
    
    local new_commit
    new_commit=$(git rev-parse HEAD)
    log_info "Backend updated: ${current_commit:0:8} -> ${new_commit:0:8}"
    cd "$WORK_DIR"
    return 0
}

clone_backend() {
    git clone "$BACKEND_REPO_URL" "$BACKEND_DIR"
    cd "$WORK_DIR"
}

get_backend_version() {
    cd "$BACKEND_DIR"
    local commit=$(git rev-parse HEAD)
    local branch=$(git rev-parse --abbrev-ref HEAD)
    cd "$WORK_DIR"
    echo "$branch@${commit:0:8}"
}

# ============================================================================
# Frontend Deployment Functions
# ============================================================================

check_frontend_updates() {
    log_info "Checking frontend for updates..."
    
    mkdir -p "$FRONTEND_DIR"
    
    local latest_version
    latest_version=$(curl -s "https://api.github.com/repos/UWA-CITS5206-DMR/react-ui/releases/latest" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    
    if [ -z "$latest_version" ]; then
        log_error "Failed to fetch latest frontend version"
        return 2
    fi
    
    log_info "Latest frontend version: $latest_version"
    
    if [ -f "$FRONTEND_VERSION_FILE" ]; then
        local current_version
        current_version=$(cat "$FRONTEND_VERSION_FILE")
        log_info "Current frontend version: $current_version"
        
        if [ "$current_version" = "$latest_version" ]; then
            log_info "Frontend is up to date"
            return 1
        fi
        
        log_info "Updating: $current_version -> $latest_version"
    fi
    
    download_frontend "$latest_version"
}

download_frontend() {
    local version=$1
    local temp_file="/tmp/react-ui-dist-$$.tar.gz"
    local download_url="$FRONTEND_REPO_URL/releases/latest/download/react-ui-dist.tar.gz"
    
    log_info "Downloading frontend..."
    
    if ! wget -q --show-progress -O "$temp_file" "$download_url"; then
        log_error "Failed to download frontend"
        rm -f "$temp_file"
        return 2
    fi
    
    log_info "Extracting frontend..."
    if ! tar -xzf "$temp_file" -C "$FRONTEND_DIR" --strip-components=1 2>/dev/null; then
        log_error "Failed to extract frontend"
        rm -f "$temp_file"
        return 2
    fi
    
    echo "$version" > "$FRONTEND_VERSION_FILE"
    rm -f "$temp_file"
    log_info "Frontend deployed: $version"
    
    return 0
}

# ============================================================================
# Docker Deployment Functions
# ============================================================================

check_data_directory() {
    log_info "Checking data directory..."
    
    local data_dir="$BACKEND_DIR/data"
    local db_file="$data_dir/db.sqlite3"
    local static_dir="$data_dir/staticfiles"
    
    # Check if database exists
    if [ ! -f "$db_file" ]; then
        log_warn "Database file not found: $db_file"
        return 1
    fi
    
    # Check if staticfiles directory exists and is not empty
    if [ ! -d "$static_dir" ] || [ -z "$(ls -A "$static_dir" 2>/dev/null)" ]; then
        log_warn "Static files directory not found or empty: $static_dir"
        return 1
    fi
    
    log_info "Data directory contains database and static files"
    return 0
}

check_container_running() {
    local container_name=$1
    
    if docker ps --format '{{.Names}}' | grep -q "^${container_name}$"; then
        return 0
    else
        return 1
    fi
}

ensure_containers_running() {
    log_info "Checking container status..."
    
    local containers=("dmrserver" "dmrnginx")
    local all_running=true
    
    for container in "${containers[@]}"; do
        if check_container_running "$container"; then
            log_info "Container '$container' is running"
        else
            log_warn "Container '$container' is not running"
            all_running=false
        fi
    done
    
    if [ "$all_running" = false ]; then
        log_info "Starting containers..."
        if ! docker compose up -d; then
            log_error "Failed to start containers"
            return 1
        fi
        
        # Verify containers started successfully
        for container in "${containers[@]}"; do
            if check_container_running "$container"; then
                log_info "Container '$container' started successfully"
            else
                log_error "Container '$container' failed to start"
                return 1
            fi
        done
    fi
    
    return 0
}

deploy_with_docker() {
    local backend_updated=$1
    local frontend_updated=$2
    
    if [ "$backend_updated" -ne 0 ] && [ "$frontend_updated" -ne 0 ]; then
        return 1
    fi
    
    if [ "$backend_updated" -eq 0 ]; then
        log_info "Rebuilding backend..."
        if ! docker compose up -d --build; then
            log_error "Docker compose failed"
            return 2
        fi
    elif [ "$frontend_updated" -eq 0 ]; then
        log_info "Restarting dmrnginx..."
        if ! docker compose restart dmrnginx; then
            log_error "Docker restart failed"
            return 2
        fi
    fi

    # Ensure all containers are running
    if ! ensure_containers_running; then
        log_error "Failed to ensure containers are running"
        return 2
    fi
    
    return 0
}

run_backend_migrations() {
    log_info "Running migrations..."
    if ! docker exec -it dmrserver uv run python manage.py migrate; then
        log_error "Migrations failed"
        return 1
    fi
    
    log_info "Collecting static files..."
    if ! docker exec -it dmrserver uv run python manage.py collectstatic --noinput; then
        log_error "Static files collection failed"
        return 1
    fi
    
    return 0
}

# ============================================================================
# Main Deployment Logic
# ============================================================================

main() {
    cd "$WORK_DIR" || exit 1
    
    log_info "=== Starting Deployment ==="
    
    local backend_updated=0
    check_backend_updates && backend_updated=0 || backend_updated=$?
    
    local frontend_updated=0
    check_frontend_updates && frontend_updated=0 || frontend_updated=$?
    
    if [ "$backend_updated" -eq 2 ] || [ "$frontend_updated" -eq 2 ]; then
        log_error "Deployment failed"
        exit 1
    fi
    
    if [ "$backend_updated" -ne 0 ] && [ "$frontend_updated" -ne 0 ]; then
        log_info "=== No updates found ==="
        
        # Even if no updates, ensure containers are running
        if ! ensure_containers_running; then
            log_error "Failed to ensure containers are running"
            exit 1
        fi
        
        log_info "=== All containers verified ==="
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
        log_info "=== Backend deployed ==="
    else
        log_info "=== Frontend deployed ==="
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
    
    log_info "=== Deployment successful ==="
}

# ============================================================================
# Execute Main Function
# ============================================================================

main
