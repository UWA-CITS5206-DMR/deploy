# Deploy Scripts Structure

This directory contains modularized deployment scripts for the DMR system.

## File Structure

```plain
deploy/
├── deploy.sh                 # Main entry point (77 lines)
├── deploy.sh.backup          # Original monolithic version (803 lines)
└── scripts/
    ├── common.sh            # Common utilities and configuration (88 lines)
    ├── backend.sh           # Backend deployment logic (170 lines)
    ├── frontend.sh          # Frontend deployment logic (126 lines)
    ├── docker.sh            # Docker management (169 lines)
    └── commands.sh          # Command implementations (239 lines)
```

## Module Responsibilities

### deploy.sh (Main Entry)

- Command line argument parsing
- Module loading orchestration
- Dispatches commands to appropriate handlers

### scripts/common.sh

- Configuration variables (WORK_DIR, BACKEND_DIR, etc.)
- Logging functions (log_info, log_warn, log_error, log_success)
- Utility functions (confirm, show_usage)
- Shared environment setup

### scripts/backend.sh

- `check_backend_updates()` - Check Git for backend updates
- `clone_backend()` - Clone backend repository
- `get_backend_version()` - Get current backend version
- `force_rebuild_backend()` - Force backend rebuild
- `run_backend_migrations()` - Execute Django migrations
- `check_data_directory()` - Verify database and static files

### scripts/frontend.sh

- `check_frontend_updates()` - Check GitHub releases for updates
- `download_frontend()` - Download and extract frontend release
- `get_frontend_version()` - Get current frontend version
- `force_rebuild_frontend()` - Force frontend redownload

### scripts/docker.sh

- `check_docker_available()` - Verify Docker installation
- `check_container_running()` - Check if container is running
- `check_container_exists()` - Check if container exists
- `stop_containers()` - Stop all containers
- `remove_containers()` - Remove all containers
- `remove_images()` - Remove Docker images
- `ensure_containers_running()` - Ensure containers are up
- `deploy_with_docker()` - Deploy using Docker Compose

### scripts/commands.sh

- `cmd_update()` - Update command implementation
- `cmd_build()` - Build command implementation
- `cmd_rebuild()` - Rebuild command implementation
- `cmd_status()` - Status command implementation

## Benefits of Modularization

1. **Maintainability**: Each module has a single responsibility
2. **Readability**: Easier to find and understand specific functionality
3. **Testing**: Individual modules can be tested separately
4. **Reusability**: Functions can be imported and used in other scripts
5. **Collaboration**: Multiple developers can work on different modules

## Code Statistics

- **Old monolithic file**: 803 lines
- **New modular structure**: 869 lines total (8% increase)
  - Main entry point: 77 lines (90% reduction)
  - Average module size: ~158 lines
  - Easier to navigate and maintain

## Usage

The usage remains exactly the same as before:

```bash
# Update deployment
./deploy.sh update

# Force rebuild
./deploy.sh build --force

# Clean rebuild
./deploy.sh rebuild

# Check status
./deploy.sh status

# Show help
./deploy.sh help
```

## Module Dependencies

```plain
deploy.sh
  └── commands.sh
       ├── common.sh (utilities, logging, config)
       ├── backend.sh (backend operations)
       │    └── common.sh
       ├── frontend.sh (frontend operations)
       │    └── common.sh
       └── docker.sh (Docker operations)
            └── common.sh
```

All modules source `common.sh` for shared functionality.

## Adding New Features

To add new functionality:

1. **New backend feature**: Add to `scripts/backend.sh`
2. **New frontend feature**: Add to `scripts/frontend.sh`
3. **New Docker feature**: Add to `scripts/docker.sh`
4. **New command**: Add to `scripts/commands.sh` and wire it up in `deploy.sh`
5. **New utility**: Add to `scripts/common.sh`

## Backward Compatibility

The original monolithic `deploy.sh` is saved as `deploy.sh.backup` for reference.
The new modular version maintains 100% backward compatibility with the same commands and options.
