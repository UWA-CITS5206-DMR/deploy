#!/bin/bash

# Backend deployment functions for DMR system

# Source common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# ============================================================================
# Backend Deployment Functions
# ============================================================================

# Check for backend updates
check_backend_updates() {
    log_info "Checking backend for updates..."
    
    if [ ! -d "$BACKEND_DIR" ]; then
        log_info "Backend directory not found. Cloning repository..."
        clone_backend
        return 0
    fi
    
    cd "$BACKEND_DIR" || return 2
    
    # Check if it's a valid git repository
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        log_error "Backend directory exists but is not a git repository"
        log_error "Please remove $BACKEND_DIR and try again, or use 'rebuild' command"
        cd "$WORK_DIR"
        return 2
    fi
    
    local current_commit
    local current_branch
    current_commit=$(git rev-parse HEAD)
    current_branch=$(git rev-parse --abbrev-ref HEAD)
    log_info "Current backend: $current_branch@${current_commit:0:8}"
    
    # Check for uncommitted changes
    if ! git diff-index --quiet HEAD -- 2>/dev/null; then
        log_warn "Backend has uncommitted changes"
        if [ "$FORCE" != true ]; then
            log_warn "Use --force to continue anyway, or commit/stash changes"
            cd "$WORK_DIR"
            return 2
        fi
    fi
    
    if ! git fetch origin "$current_branch" 2>/dev/null; then
        log_warn "Failed to fetch from remote (network issue?)"
        log_warn "Continuing with current version"
        cd "$WORK_DIR"
        return 1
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
    
    if ! git pull origin "$current_branch"; then
        log_error "Failed to pull backend updates"
        cd "$WORK_DIR"
        return 2
    fi
    
    local new_commit
    new_commit=$(git rev-parse HEAD)
    log_success "Backend updated: ${current_commit:0:8} -> ${new_commit:0:8}"
    cd "$WORK_DIR"
    return 0
}

# Clone backend repository
clone_backend() {
    if ! git clone "$BACKEND_REPO_URL" "$BACKEND_DIR"; then
        log_error "Failed to clone backend repository"
        return 1
    fi
    log_success "Backend repository cloned"
    cd "$WORK_DIR"
    return 0
}

# Get backend version information
get_backend_version() {
    if [ ! -d "$BACKEND_DIR" ]; then
        echo "not-installed"
        return
    fi
    cd "$BACKEND_DIR" 2>/dev/null || { echo "error"; return; }
    local commit=$(git rev-parse HEAD 2>/dev/null || echo "unknown")
    local branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
    cd "$WORK_DIR"
    echo "$branch@${commit:0:8}"
}

# Force backend rebuild
force_rebuild_backend() {
    log_info "Forcing backend rebuild..."
    return 0  # Signal that rebuild is needed
}

# Run backend migrations
run_backend_migrations() {
    if [ "$SKIP_MIGRATIONS" = true ]; then
        log_info "Skipping migrations (--skip-migrations flag set)"
        return 0
    fi
    
    log_info "Running database migrations..."
    
    if ! check_container_running "dmrserver"; then
        log_error "Backend container is not running"
        log_error "Start it with: docker compose up -d dmrserver"
        return 1
    fi
    
    if ! docker exec dmrserver uv run python manage.py migrate 2>&1; then
        log_error "Migrations failed"
        log_error "Check backend logs: docker logs dmrserver"
        return 1
    fi
    log_success "Migrations completed"
    
    log_info "Collecting static files..."
    if ! docker exec dmrserver uv run python manage.py collectstatic --noinput 2>&1; then
        log_warn "Static files collection failed (non-critical)"
        log_warn "You may need to run manually: docker exec dmrserver uv run python manage.py collectstatic"
    else
        log_success "Static files collected"
    fi
    
    return 0
}

# Check data directory status
check_data_directory() {
    log_info "Checking data directory..."
    
    local data_dir="$BACKEND_DIR/data"
    local db_file="$data_dir/db.sqlite3"
    local static_dir="$data_dir/static"
    
    # Check if database exists
    if [ ! -f "$db_file" ]; then
        log_warn "Database file not found: $db_file"
        log_warn "Will run migrations to initialize database"
        return 1
    fi
    
    # Check if staticfiles directory exists and is not empty
    if [ ! -d "$static_dir" ] || [ -z "$(ls -A "$static_dir" 2>/dev/null)" ]; then
        log_warn "Static files directory not found or empty: $static_dir"
        log_warn "Will run collectstatic to gather static files"
        return 1
    fi
    
    log_info "Data directory OK (database and static files present)"
    return 0
}
