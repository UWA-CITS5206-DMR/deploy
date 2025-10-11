#!/bin/bash

# Common utilities and helper functions for DMR deployment

# ============================================================================
# Configuration Variables
# ============================================================================

export WORK_DIR="${WORK_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
export BACKEND_REPO_URL="https://github.com/UWA-CITS5206-DMR/dmrserver"
export FRONTEND_REPO_URL="https://github.com/UWA-CITS5206-DMR/react-ui"
export BACKEND_DIR="$WORK_DIR/dmrserver"
export FRONTEND_DIR="$WORK_DIR/react/public"
export REACT_DIR="$WORK_DIR/react"
export FRONTEND_VERSION_FILE="$REACT_DIR/.version"
export ENV_FILE="$WORK_DIR/dmrserver.env"

# Default flags
export FORCE="${FORCE:-false}"
export SKIP_MIGRATIONS="${SKIP_MIGRATIONS:-false}"

# ============================================================================
# Logging Functions
# ============================================================================

log_info() {
    echo -e "\033[0;32m[INFO]\033[0m $1"
}

log_warn() {
    echo -e "\033[1;33m[WARN]\033[0m $1"
}

log_error() {
    echo -e "\033[0;31m[ERROR]\033[0m $1"
}

log_success() {
    echo -e "\033[0;32m[SUCCESS]\033[0m $1"
}

# ============================================================================
# Utility Functions
# ============================================================================

# Confirm action with user
confirm() {
    if [ "$FORCE" = true ]; then
        return 0
    fi
    
    local prompt="$1"
    read -p "$prompt [y/N]: " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        return 0
    else
        return 1
    fi
}

# Check if environment file exists
check_env_file() {
    if [ ! -f "$ENV_FILE" ]; then
        log_error "Environment file not found: $ENV_FILE"
        echo
        log_info "Please create the environment file first:"
        echo
        echo "  cp dmrserver.env.example dmrserver.env"
        echo "  nano dmrserver.env  # Edit settings as needed"
        echo
        log_info "See docs/AUTOMATED_DEPLOYMENT.md for details"
        return 1
    fi
    
    return 0
}

# Show usage information
show_usage() {
    cat << EOF
DMR Deployment Script

USAGE:
    ./deploy.sh [COMMAND] [OPTIONS]

COMMANDS:
    update          Check for updates and deploy if available (default)
    build           Force rebuild without checking for updates
    rebuild         Clean rebuild (removes containers and images)
    status          Show current deployment status
    help            Show this help message

OPTIONS:
    --force         Skip confirmation prompts
    --skip-migrations  Skip running database migrations

EXAMPLES:
    ./deploy.sh                    # Update if new version available
    ./deploy.sh update             # Same as above
    ./deploy.sh build --force      # Force rebuild without prompts
    ./deploy.sh rebuild            # Complete clean rebuild
    ./deploy.sh status             # Check current status

EOF
}
