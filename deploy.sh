#!/bin/bash

set -e  # Exit on error

# ============================================================================
# Configuration
# ============================================================================
WORK_DIR=$(cd $(dirname $0) && pwd)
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
        log_info "Backend directory not found. Will clone repository."
        clone_backend
        return 0  # Backend updated (newly cloned)
    fi
    
    cd "$BACKEND_DIR"
    
    # Get current commit and branch info
    local current_commit=$(git rev-parse HEAD)
    local current_branch=$(git rev-parse --abbrev-ref HEAD)
    log_info "Current backend: $current_branch@${current_commit:0:8}"
    
    # Fetch latest changes from remote without merging
    log_info "Fetching latest changes from remote..."
    if ! git fetch origin "$current_branch" 2>/dev/null; then
        log_warn "Failed to fetch from remote. Will try to pull."
        cd "$WORK_DIR"
        return 0  # Assume update needed
    fi
    
    # Compare local HEAD with remote HEAD
    local remote_commit=$(git rev-parse origin/"$current_branch")
    
    if [ "$current_commit" = "$remote_commit" ]; then
        log_info "Backend is up to date with remote."
        cd "$WORK_DIR"
        return 1  # Not updated
    fi
    
    # Check if local is behind remote
    local behind_count=$(git rev-list --count HEAD..origin/"$current_branch")
    local ahead_count=$(git rev-list --count origin/"$current_branch"..HEAD)
    
    if [ "$behind_count" -gt 0 ]; then
        log_info "Backend is $behind_count commit(s) behind remote. Pulling changes..."
        if [ "$ahead_count" -gt 0 ]; then
            log_warn "Local has $ahead_count unpushed commit(s). This may cause conflicts."
        fi
        
        # Pull changes
        git pull origin "$current_branch"
        local new_commit=$(git rev-parse HEAD)
        log_info "Backend updated: ${current_commit:0:8} -> ${new_commit:0:8}"
        cd "$WORK_DIR"
        return 0  # Updated
    fi
    
    if [ "$ahead_count" -gt 0 ]; then
        log_warn "Local is $ahead_count commit(s) ahead of remote. No pull needed."
        cd "$WORK_DIR"
        return 1  # Not updated (but ahead)
    fi
    
    # Diverged state
    log_warn "Local and remote have diverged. Pulling changes..."
    git pull origin "$current_branch"
    cd "$WORK_DIR"
    return 0  # Updated
}

clone_backend() {
    log_info "Cloning backend repository from $BACKEND_REPO_URL..."
    git clone "$BACKEND_REPO_URL" "$BACKEND_DIR"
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
    
    # Get the latest release version from GitHub API
    local latest_version=$(curl -s "https://api.github.com/repos/UWA-CITS5206-DMR/react-ui/releases/latest" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    
    if [ -z "$latest_version" ]; then
        log_error "Failed to fetch latest frontend version from GitHub API."
        return 2  # Error
    fi
    
    log_info "Latest frontend version: $latest_version"
    
    # Check if the current version matches the latest version
    if [ -f "$FRONTEND_VERSION_FILE" ]; then
        local current_version=$(cat "$FRONTEND_VERSION_FILE")
        log_info "Current frontend version: $current_version"
        
        if [ "$current_version" = "$latest_version" ]; then
            log_info "Frontend is up to date."
            return 1  # Not updated
        fi
        
        log_info "Frontend needs update: $current_version -> $latest_version"
    else
        log_info "No frontend version file found. Will download frontend."
    fi
    
    # Download and extract frontend
    download_frontend "$latest_version"
    return $?
}

download_frontend() {
    local version=$1
    local temp_file="/tmp/react-ui-dist-$$.tar.gz"
    local download_url="$FRONTEND_REPO_URL/releases/latest/download/react-ui-dist.tar.gz"
    
    log_info "Downloading frontend from $download_url..."
    
    if ! wget -q --show-progress -O "$temp_file" "$download_url"; then
        log_error "Failed to download frontend."
        rm -f "$temp_file"
        return 2  # Error
    fi
    
    log_info "Extracting frontend to $FRONTEND_DIR..."
    if ! tar -xzf "$temp_file" -C "$FRONTEND_DIR" --strip-components=1 2>/dev/null; then
        log_error "Failed to extract frontend."
        rm -f "$temp_file"
        return 2  # Error
    fi
    
    # Save version
    echo "$version" > "$FRONTEND_VERSION_FILE"
    log_info "Frontend version saved: $version"
    
    # Clean up
    rm -f "$temp_file"
    log_info "Frontend deployed successfully."
    
    return 0  # Updated
}

# ============================================================================
# Docker Deployment Functions
# ============================================================================

deploy_with_docker() {
    local backend_updated=$1
    local frontend_updated=$2
    
    if [ $backend_updated -eq 0 ]; then
        log_info "Backend updated. Rebuilding Docker image..."
        docker compose up -d --build
    elif [ $frontend_updated -eq 0 ]; then
        log_info "Only frontend updated. Restarting Nginx..."
        docker compose restart nginx
    else
        log_info "No updates detected. Skipping Docker operations."
        return 1
    fi
    
    if [ $? -ne 0 ]; then
        log_error "Docker compose failed."
        return 2
    fi
    
    log_info "Waiting for containers to be ready..."
    sleep 5
    
    return 0
}

run_backend_migrations() {
    log_info "Running Django migrations..."
    docker exec -it dmrserver uv run python manage.py migrate
    
    log_info "Collecting static files..."
    docker exec -it dmrserver uv run python manage.py collectstatic --noinput
    
    local backend_version=$(get_backend_version)
    log_info "Backend deployed: $backend_version"
}

# ============================================================================
# Main Deployment Logic
# ============================================================================

main() {
    cd "$WORK_DIR"
    
    log_info "=== Starting Deployment ==="
    log_info "Work directory: $WORK_DIR"
    
    # Check for updates
    check_backend_updates
    local backend_updated=$?
    
    check_frontend_updates
    local frontend_updated=$?
    
    # Handle errors
    if [ $backend_updated -eq 2 ] || [ $frontend_updated -eq 2 ]; then
        log_error "Deployment failed due to errors."
        exit 1
    fi
    
    # Check if any updates are needed
    if [ $backend_updated -ne 0 ] && [ $frontend_updated -ne 0 ]; then
        log_info "=== No updates detected ==="
        log_info "Both frontend and backend are up to date."
        log_info "Use 'docker compose restart' if you need to restart services."
        exit 0
    fi
    
    # Deploy with Docker
    deploy_with_docker $backend_updated $frontend_updated
    if [ $? -eq 2 ]; then
        log_error "Docker deployment failed."
        exit 1
    elif [ $? -eq 1 ]; then
        # No deployment needed
        exit 0
    fi
    
    # Run migrations if backend was updated
    if [ $backend_updated -eq 0 ]; then
        run_backend_migrations
        log_info "=== Backend deployment completed ==="
    else
        log_info "=== Frontend deployment completed ==="
    fi
    
    log_info "=== Deployment successful ==="
}

# ============================================================================
# Execute Main Function
# ============================================================================

main
