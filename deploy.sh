#!/bin/bash

# DMR Deployment Script
# Automated deployment tool for Digital Medical Records system
# Usage: ./deploy.sh [command] [options]

# ============================================================================
# Setup and Module Loading
# ============================================================================

# Get script directory and set WORK_DIR
export WORK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load command module (which loads all other modules)
SCRIPT_DIR="$WORK_DIR/scripts"
source "$SCRIPT_DIR/commands.sh"

# ============================================================================
# Parse Command Line Arguments
# ============================================================================

main() {
    cd "$WORK_DIR" || exit 1
    
    # Parse command line arguments
    local command="update"
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            update|build|rebuild|status|help)
                command=$1
                shift
                ;;
            --force)
                export FORCE=true
                shift
                ;;
            --skip-migrations)
                export SKIP_MIGRATIONS=true
                shift
                ;;
            *)
                log_error "Unknown option: $1"
                show_usage
                exit 1
                ;;
        esac
    done
    
    # Execute command
    case $command in
        update)
            cmd_update
            ;;
        build)
            cmd_build
            ;;
        rebuild)
            cmd_rebuild
            ;;
        status)
            cmd_status
            ;;
        help)
            show_usage
            exit 0
            ;;
        *)
            log_error "Unknown command: $command"
            show_usage
            exit 1
            ;;
    esac
}

# Execute main function
main "$@"
