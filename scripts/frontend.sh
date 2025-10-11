#!/bin/bash

# Frontend deployment functions for DMR system

# Source common utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/common.sh"

# ============================================================================
# Frontend Deployment Functions
# ============================================================================

# Check for frontend updates
check_frontend_updates() {
    log_info "Checking frontend for updates..."
    
    mkdir -p "$FRONTEND_DIR"
    mkdir -p "$REACT_DIR"
    
    local latest_version
    latest_version=$(curl -s "https://api.github.com/repos/UWA-CITS5206-DMR/react-ui/releases/latest" | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    
    if [ -z "$latest_version" ]; then
        log_error "Failed to fetch latest frontend version (network issue or no releases)"
        log_error "Check your internet connection or visit: $FRONTEND_REPO_URL/releases"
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
    else
        log_info "No current frontend version found, will install: $latest_version"
    fi
    
    download_frontend "$latest_version"
}

# Download frontend release
download_frontend() {
    local version=$1
    local temp_file="/tmp/react-ui-dist-$$.tar.gz"
    local download_url="$FRONTEND_REPO_URL/releases/latest/download/react-ui-dist.tar.gz"
    
    log_info "Downloading frontend..."
    
    # Try wget first, fall back to curl
    if command -v wget &> /dev/null; then
        if ! wget -q --show-progress -O "$temp_file" "$download_url" 2>&1; then
            log_error "Failed to download frontend with wget"
            rm -f "$temp_file"
            return 2
        fi
    elif command -v curl &> /dev/null; then
        if ! curl -L -o "$temp_file" "$download_url" --progress-bar; then
            log_error "Failed to download frontend with curl"
            rm -f "$temp_file"
            return 2
        fi
    else
        log_error "Neither wget nor curl available. Please install one of them."
        return 2
    fi
    
    log_info "Extracting frontend..."
    
    # Backup existing frontend if it exists
    if [ -d "$FRONTEND_DIR" ] && [ "$(ls -A "$FRONTEND_DIR")" ]; then
        local backup_name="$FRONTEND_DIR.backup.$(date +%s)"
        mv "$FRONTEND_DIR" "$backup_name"
        mkdir -p "$FRONTEND_DIR"
        log_info "Previous frontend backed up to: $backup_name"
    fi
    
    if ! tar -xzf "$temp_file" -C "$FRONTEND_DIR" --strip-components=1 2>/dev/null; then
        log_error "Failed to extract frontend"
        rm -f "$temp_file"
        # Restore backup if extraction failed
        if [ -d "$backup_name" ]; then
            rm -rf "$FRONTEND_DIR"
            mv "$backup_name" "$FRONTEND_DIR"
            log_warn "Restored previous frontend version"
        fi
        return 2
    fi
    
    echo "$version" > "$FRONTEND_VERSION_FILE"
    rm -f "$temp_file"
    
    # Remove backup after successful extraction
    if [ -d "$backup_name" ]; then
        rm -rf "$backup_name"
    fi
    
    log_success "Frontend deployed: $version"
    return 0
}

# Get frontend version
get_frontend_version() {
    if [ -f "$FRONTEND_VERSION_FILE" ]; then
        cat "$FRONTEND_VERSION_FILE"
    else
        echo "not-installed"
    fi
}

# Force frontend rebuild
force_rebuild_frontend() {
    log_info "Forcing frontend redownload..."
    
    # Remove version file to force redownload
    rm -f "$FRONTEND_VERSION_FILE"
    check_frontend_updates
    return $?
}
