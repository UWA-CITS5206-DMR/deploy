# Automated Deployment Guide

## Overview

This guide covers automated deployment of the Digital Medical Records (DMR) system using the `deploy.sh` script. The script automatically checks for updates, downloads new versions, and deploys both backend and frontend components using Docker.

**What it does:**

- Checks for backend and frontend updates from GitHub
- Downloads and deploys updates automatically
- Manages Docker containers
- Runs database migrations
- Provides detailed logging and error messages

## Prerequisites

- **Docker Desktop** (20.10+) - [Installation Guide](https://docs.docker.com/get-docker/)
- **Git** (2.20+)
- **Internet connection** - Required to check for updates and download releases
- **wget or curl** - For downloading frontend releases (usually pre-installed)

Verify prerequisites:

```bash
docker --version
docker compose version
git --version
```

## Quick Start

1. **Clone this repository:**

   ```bash
   git clone https://github.com/UWA-CITS5206-DMR/deploy
   cd deploy
   ```

2. **Configure environment:**

   ```bash
   cp dmrserver.env.example dmrserver.env
   nano dmrserver.env  # Edit settings as needed
   ```

3. **Run deployment:**

   ```bash
   chmod +x deploy.sh
   ./deploy.sh
   ```

The script will automatically:

- Clone the backend repository (first time only)
- Download the latest frontend release
- Build and start Docker containers
- Run database migrations
- Verify everything is running

Access the application at: `http://localhost:8000`

## Usage

The deploy script supports several commands:

### Update (Default)

Check for updates and deploy if available:

```bash
./deploy.sh
# or explicitly:
./deploy.sh update
```

This is the standard command for regular updates. It will:

- Check both backend and frontend for updates
- Only deploy if updates are found
- Automatically handle Docker container rebuilds
- Run migrations if backend was updated

### Build

Force rebuild without checking for updates:

```bash
./deploy.sh build
```

Use this when:

- You want to rebuild after manual code changes
- Testing configuration changes
- Forcing a fresh build

### Rebuild

Complete clean rebuild (removes containers and images):

```bash
./deploy.sh rebuild
```

Use this when:

- Deployment is broken and you want to start fresh
- Disk space is limited and you want to clean up
- Major issues that require complete reset

**Warning:** This stops and removes all containers and images.

### Status

Check current deployment status:

```bash
./deploy.sh status
```

Shows:

- Backend and frontend versions
- Container status (running/stopped)
- Database and static files status

### Options

- `--force` - Skip confirmation prompts
- `--skip-migrations` - Skip running database migrations

**Examples:**

```bash
# Force rebuild without prompts
./deploy.sh rebuild --force

# Build without running migrations
./deploy.sh build --skip-migrations
```

## What Happens During Deployment

### 1. Update Check

**Backend:**

- If `dmrserver/` doesn't exist, clones from GitHub
- Checks current commit vs remote
- Pulls updates if behind

**Frontend:**

- Queries GitHub API for latest release
- Compares with local `react/.version` file
- Downloads and extracts if new version available

### 2. Docker Deployment

**If backend updated:**

- Rebuilds backend Docker image: `docker compose up -d --build dmrserver`

**If frontend updated:**

- Restarts nginx container: `docker compose restart dmrnginx`

### 3. Database Setup

**If backend was updated or first deployment:**

- Runs migrations: `docker exec dmrserver uv run python manage.py migrate`
- Collects static files: `docker exec dmrserver uv run python manage.py collectstatic --noinput`

## Verification

After deployment, verify everything is working:

```bash
# Check container status
docker compose ps

# Check logs
docker logs dmrserver --tail 50
docker logs dmrnginx --tail 50

# Test the application
curl http://localhost:8000/api/
```

Or use the built-in status command:

```bash
./deploy.sh status
```

## Scheduled Updates (Optional)

To automatically check for updates daily, add a cron job:

```bash
# Edit crontab
crontab -e

# Add this line (runs daily at 2 AM)
0 2 * * * cd /path/to/deploy && ./deploy.sh >> /var/log/dmr-deploy.log 2>&1
```

## Troubleshooting

### Script Fails

1. Check prerequisites are installed
2. Use `rebuild` command for clean start
3. See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) for detailed help

### Containers Won't Start

```bash
# Check logs
docker logs dmrserver
docker logs dmrnginx

# Try rebuilding
./deploy.sh rebuild --force
```

### Database Migration Errors

```bash
# Run migrations manually
docker exec dmrserver uv run python manage.py migrate

# If that fails, check backend logs
docker logs dmrserver
```

### Network/Download Issues

- Check internet connection
- Verify you can access GitHub: `ping github.com`
- Try downloading release manually from [react-ui releases](https://github.com/UWA-CITS5206-DMR/react-ui/releases)

## Next Steps

- **Configuration:** See backend README for environment variable details
- **Manual Deployment:** See [MANUAL_DEPLOYMENT.md](./MANUAL_DEPLOYMENT.md) for manual setup
- **Troubleshooting:** See [TROUBLESHOOTING.md](./TROUBLESHOOTING.md) for common issues

## Repository Structure

This deployment repository uses:

- `compose.yaml` - Docker Compose configuration
- `nginx/` - Nginx web server configuration
- `dmrserver.env` - Backend environment variables
- `dmrserver/` - Backend code (auto-cloned from [UWA-CITS5206-DMR/dmrserver](https://github.com/UWA-CITS5206-DMR/dmrserver))
- `react/public/` - Frontend build (auto-downloaded from [UWA-CITS5206-DMR/react-ui](https://github.com/UWA-CITS5206-DMR/react-ui) releases)

For building from source, see the respective repository READMEs:

- Backend: [dmrserver README](https://github.com/UWA-CITS5206-DMR/dmrserver)
- Frontend: [react-ui README](https://github.com/UWA-CITS5206-DMR/react-ui)
