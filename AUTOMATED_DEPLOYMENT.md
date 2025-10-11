# Automated Deployment Guide

## Overview

This document provides a comprehensive guide for deploying the Digital Medical Records (DMR) system using the automated `deploy.sh` script. The automated deployment system is designed to streamline the process of updating and deploying both the backend and frontend components of the DMR application with minimal manual intervention.

### What is deploy.sh?

`deploy.sh` is an intelligent deployment automation script that:

- **Monitors for updates**: Automatically checks both backend and frontend repositories for new versions
- **Downloads updates**: Pulls the latest backend code and downloads pre-built frontend releases
- **Manages Docker containers**: Rebuilds and restarts services as needed
- **Runs migrations**: Executes database migrations and collects static files automatically
- **Provides feedback**: Offers clear, color-coded logging throughout the deployment process

The script is idempotent, meaning you can run it multiple times safely. If no updates are available, it will simply report that everything is up to date.

## How the Script Works

The `deploy.sh` script follows a logical, multi-stage deployment workflow. Understanding this workflow will help you troubleshoot issues and customize the deployment process if needed.

### Stage 1: Backend Update Check

**Purpose**: Ensure the backend code is up to date with the latest version from GitHub.

**Process**:

1. **Check if backend directory exists**
   - If the `dmrserver/` directory doesn't exist, the script clones the repository
   - Repository URL: `https://github.com/UWA-CITS5206-DMR/dmrserver`

2. **Fetch latest changes**
   - Retrieves information about new commits from the remote repository
   - Compares local commit hash with remote commit hash
   - Determines if updates are available

3. **Pull updates if needed**
   - If new commits are found, pulls the latest changes
   - Reports the number of commits behind and updates accordingly
   - Logs the commit hash transition (e.g., `abc12345 -> def67890`)

**Output Example**:

```
[INFO] Checking backend for updates...
[INFO] Current backend: main@abc12345
[INFO] Backend is 3 commit(s) behind. Pulling changes...
[INFO] Backend updated: abc12345 -> def67890
```

### Stage 2: Frontend Update Check

**Purpose**: Ensure the frontend assets are the latest published release.

**Process**:

1. **Query GitHub API**
   - Fetches the latest release tag from the react-ui repository
   - Uses GitHub's REST API: `https://api.github.com/repos/UWA-CITS5206-DMR/react-ui/releases/latest`

2. **Compare versions**
   - Reads the current version from `.version` file in `react/public/`
   - Compares with the latest release tag

3. **Download if needed**
   - If a new version is available, downloads the pre-built release artifact
   - Downloads: `react-ui-dist.tar.gz` from the latest release
   - Extracts files to `react/public/` directory
   - Updates the `.version` file

**Output Example**:

```
[INFO] Checking frontend for updates...
[INFO] Latest frontend version: v1.2.0
[INFO] Current frontend version: v1.1.0
[INFO] Updating: v1.1.0 -> v1.2.0
[INFO] Downloading frontend...
[INFO] Extracting frontend...
[INFO] Frontend deployed: v1.2.0
```

### Stage 3: Docker Deployment

**Purpose**: Rebuild or restart Docker containers based on what was updated.

**Process**:

1. **Determine deployment strategy**
   - If backend was updated: Rebuild the backend Docker image
   - If only frontend was updated: Restart nginx container
   - If both updated: Rebuild backend and restart nginx

2. **Execute Docker commands**
   - Backend update: Runs `docker compose up -d --build`
   - Frontend update: Runs `docker compose restart nginx`

3. **Wait for containers to stabilize**
   - Adds a 5-second pause to allow services to start properly

**Output Example**:

```
[INFO] Rebuilding backend...
[+] Building 45.2s (12/12) FINISHED
[+] Running 2/2
 ✔ Container dmrserver  Started
 ✔ Container nginx      Started
```

### Stage 4: Database Migrations (Backend Only)

**Purpose**: Apply database schema changes and collect static files after a backend update.

**Process**:

1. **Run Django migrations**
   - Executes: `docker exec -it dmrserver uv run python manage.py migrate`
   - Applies any pending database migrations
   - Updates database schema to match the current code

2. **Collect static files**
   - Executes: `docker exec -it dmrserver uv run python manage.py collectstatic --noinput`
   - Gathers all static files (CSS, JavaScript, images) into a single location
   - Required for Django to serve static content properly

**Output Example**:

```
[INFO] Running migrations...
Operations to perform:
  Apply all migrations: admin, auth, contenttypes, core, patients, student_groups
Running migrations:
  Applying patients.0005_new_field... OK

[INFO] Collecting static files...
120 static files copied to '/app/data/static'.
```

### Stage 5: Completion

**Purpose**: Report final deployment status and clean up.

**Process**:

1. **Log deployment result**
   - Reports success or failure
   - Indicates which components were updated

2. **Exit with appropriate code**
   - Exit code 0: Successful deployment or no updates
   - Exit code 1: Deployment failed

**Output Example**:

```
[INFO] === Backend deployed ===
[INFO] === Deployment successful ===
```

## Prerequisites

Before using the automated deployment script, ensure your system meets the following requirements:

### System Requirements

- **Operating System**: macOS or Linux (the script uses bash)
- **Shell**: bash (zsh is also compatible)
- **Internet Connection**: Required for downloading updates from GitHub

### Required Software

1. **Docker Desktop** (version 20.10 or higher)
   - Install from: <https://www.docker.com/products/docker-desktop>
   - Verify installation: `docker --version`

2. **Docker Compose** (version 2.0 or higher)
   - Usually bundled with Docker Desktop
   - Verify installation: `docker compose version`

3. **Git** (version 2.20 or higher)
   - Verify installation: `git --version`
   - Required for cloning and updating the backend repository

4. **curl** (usually pre-installed)
   - Verify installation: `curl --version`
   - Used for API calls to GitHub

5. **wget** (for downloading frontend releases)
   - macOS: Install with `brew install wget`
   - Verify installation: `wget --version`

6. **tar** (usually pre-installed)
   - Used for extracting frontend archives
   - Verify installation: `tar --version`

### Network Access

- **GitHub API**: Must be able to access `api.github.com`
- **GitHub Releases**: Must be able to download from `github.com`
- **Docker Hub**: Must be able to pull Docker images

### File Permissions

- **Execute permission**: The `deploy.sh` script must be executable
  - Check: `ls -l deploy.sh`
  - Fix if needed: `chmod +x deploy.sh`

## Step-by-Step Deployment Instructions

Follow these steps to deploy the DMR system using the automated script.

### Step 1: Prepare the Environment

1. **Navigate to the deployment directory**:

   ```bash
   cd /path/to/deploy
   ```

2. **Verify script exists**:

   ```bash
   ls -l deploy.sh
   ```

   You should see a file with execute permissions (e.g., `-rwxr-xr-x`).

3. **Make script executable** (if not already):

   ```bash
   chmod +x deploy.sh
   ```

### Step 2: Configure Environment Variables

1. **Review the environment file**:

   ```bash
   cat dmrserver.env
   ```

2. **Edit critical settings** (if needed):

   ```bash
   nano dmrserver.env
   ```

   Key variables to review:

   - `SECRET_KEY`: **MUST** be changed in production
   - `DEBUG`: Set to `False` for production
   - `ALLOWED_HOSTS`: Add your domain name
   - `CSRF_TRUSTED_ORIGINS`: Add your full URL
   - `CORS_ALLOW_ALL_ORIGINS`: Set to `False` for production

   Example production settings:

   ```env
   SECRET_KEY=your-very-long-random-secret-key-here
   DEBUG=False
   ALLOWED_HOSTS=dmr.yourdomain.com
   CSRF_TRUSTED_ORIGINS=https://dmr.yourdomain.com
   CORS_ALLOW_ALL_ORIGINS=False
   CORS_ALLOWED_ORIGINS=https://dmr.yourdomain.com
   ```

3. **Save and exit** (Ctrl+O, Enter, Ctrl+X for nano).

### Step 3: Initial Deployment (First Time)

For the very first deployment, the script will:

- Clone the backend repository
- Download the latest frontend release
- Build Docker containers from scratch
- Run initial database migrations

**Run the deployment**:

```bash
./deploy.sh
```

**Expected output**:

```
[INFO] === Starting Deployment ===
[INFO] Checking backend for updates...
[INFO] Backend directory not found. Cloning repository...
Cloning into 'dmrserver'...
[INFO] Checking frontend for updates...
[INFO] Latest frontend version: v1.2.0
[INFO] Downloading frontend...
[INFO] Extracting frontend...
[INFO] Frontend deployed: v1.2.0
[INFO] Rebuilding backend...
[+] Building 120.5s (12/12) FINISHED
[+] Running 2/2
 ✔ Container dmrserver  Started
 ✔ Container nginx      Started
[INFO] Running migrations...
Operations to perform:
  Apply all migrations
Running migrations:
  Applying contenttypes.0001_initial... OK
  Applying auth.0001_initial... OK
  [... more migrations ...]
[INFO] Collecting static files...
120 static files copied to '/app/data/static'.
[INFO] === Backend deployed ===
[INFO] === Deployment successful ===
```

This initial deployment may take 5-10 minutes depending on your internet speed and system performance.

### Step 4: Subsequent Deployments (Updates)

For subsequent deployments, run the same command:

```bash
./deploy.sh
```

**Scenario A: Updates Available**

```
[INFO] === Starting Deployment ===
[INFO] Checking backend for updates...
[INFO] Current backend: main@abc12345
[INFO] Backend is 2 commit(s) behind. Pulling changes...
[INFO] Backend updated: abc12345 -> def67890
[INFO] Checking frontend for updates...
[INFO] Frontend is up to date
[INFO] Rebuilding backend...
[INFO] Running migrations...
[INFO] Collecting static files...
[INFO] === Backend deployed ===
[INFO] === Deployment successful ===
```

**Scenario B: No Updates**

```
[INFO] === Starting Deployment ===
[INFO] Checking backend for updates...
[INFO] Backend is up to date
[INFO] Checking frontend for updates...
[INFO] Frontend is up to date
[INFO] === No updates ===
```

### Step 5: Verify Deployment

1. **Check Docker containers are running**:

   ```bash
   docker compose ps
   ```

   Expected output:

   ```
   NAME         IMAGE           STATUS         PORTS
   dmrserver    dmr-dmrserver   Up 2 minutes   8000/tcp
   nginx        nginx:latest    Up 2 minutes   0.0.0.0:8000->8000/tcp
   ```

2. **Check container logs**:

   ```bash
   # Backend logs
   docker logs dmrserver --tail 50

   # Nginx logs
   docker logs nginx --tail 50
   ```

3. **Test the application**:

   Open your browser and navigate to:
   - `http://localhost:8000` (or your configured domain)
   - You should see the DMR login page

4. **Check API health** (optional):

   ```bash
   curl http://localhost:8000/api/
   ```

### Step 6: Schedule Automatic Updates (Optional)

You can set up a cron job to run deployments automatically.

1. **Edit crontab**:

   ```bash
   crontab -e
   ```

2. **Add a cron entry** (example: check for updates daily at 3 AM):

   ```cron
   0 3 * * * cd /path/to/deploy && ./deploy.sh >> /path/to/deploy/deployment.log 2>&1
   ```

3. **Save and exit**.

This will automatically check for and deploy updates every day at 3 AM, logging all output to `deployment.log`.

## Configuration Details

### Docker Compose Configuration

The `compose.yaml` file defines two services:

1. **dmrserver (Backend)**:
   - Built from `dmrserver/Dockerfile`
   - Runs Django with Gunicorn
   - Exposes port 8000 internally
   - Mounts volumes:
     - `./dmrserver/data:/app/data` - Persistent data (database, uploads)
     - `./dmrserver.env:/app/.env` - Environment configuration

2. **nginx (Frontend + Reverse Proxy)**:
   - Uses official nginx image
   - Exposed on port 8000 to host
   - Mounts volumes:
     - `./nginx/nginx.conf:/etc/nginx/nginx.conf` - Main config
     - `./nginx/conf.d:/etc/nginx/conf.d` - Server configs
     - `./nginx/default.d:/etc/nginx/default.d` - Proxy configs
     - `./dmrserver/data:/usr/share/nginx/html/dmrserver` - Backend static files
     - `./react/public:/usr/share/nginx/html/react` - Frontend files
     - `./log/nginx:/var/log/nginx` - Access and error logs

### Environment Variables

Key environment variables in `dmrserver.env`:

| Variable | Description | Default | Production Recommendation |
|----------|-------------|---------|---------------------------|
| `SECRET_KEY` | Django secret key for cryptographic signing | Insecure default | Generate a strong random key (50+ characters) |
| `DEBUG` | Enable debug mode | `True` | Set to `False` |
| `ALLOWED_HOSTS` | Comma-separated list of allowed hostnames | `*` | Specify your domain(s) |
| `CSRF_TRUSTED_ORIGINS` | Origins that can make cross-site requests | `localhost` | Add your production URL |
| `DATABASE_URL` | Database connection string | `sqlite://db.sqlite3` | Consider PostgreSQL for production |
| `CORS_ALLOW_ALL_ORIGINS` | Allow CORS from all origins | `True` | Set to `False` |
| `CORS_ALLOWED_ORIGINS` | Specific CORS allowed origins | - | Add your frontend URL |

### Nginx Configuration

The nginx configuration includes:

- **Reverse proxy**: Routes `/api/` requests to the Django backend
- **Static file serving**: Serves frontend React app and backend static files
- **Logging**: Access and error logs stored in `./log/nginx/`

### Data Persistence

Data is persisted in the following locations:

- **Database**: `./dmrserver/data/db.sqlite3`
- **Media files**: `./dmrserver/data/media/`
- **Static files**: `./dmrserver/data/static/`
- **Nginx logs**: `./log/nginx/`

These directories are mounted as Docker volumes, ensuring data persists across container restarts.

## Troubleshooting

### Common Issues and Solutions

#### Issue 1: "Permission denied" when running deploy.sh

**Symptoms**:

```bash
bash: ./deploy.sh: Permission denied
```

**Solution**:

```bash
chmod +x deploy.sh
./deploy.sh
```

#### Issue 2: Script fails to clone backend repository

**Symptoms**:

```
[ERROR] Failed to clone repository
fatal: unable to access 'https://github.com/UWA-CITS5206-DMR/dmrserver/': Could not resolve host
```

**Solutions**:

1. **Check internet connection**:

   ```bash
   ping -c 3 github.com
   ```

2. **Verify Git is installed**:

   ```bash
   git --version
   ```

3. **Check GitHub access**:

   ```bash
   curl -I https://github.com
   ```

#### Issue 3: Failed to fetch latest frontend version

**Symptoms**:

```
[ERROR] Failed to fetch latest frontend version
```

**Solutions**:

1. **Check GitHub API access**:

   ```bash
   curl -s https://api.github.com/repos/UWA-CITS5206-DMR/react-ui/releases/latest
   ```

2. **Check for API rate limiting**:
   - GitHub API has rate limits (60 requests/hour for unauthenticated)
   - Wait an hour or authenticate with a GitHub token

3. **Verify curl is installed**:

   ```bash
   curl --version
   ```

#### Issue 4: Frontend download fails

**Symptoms**:

```
[ERROR] Failed to download frontend
```

**Solutions**:

1. **Install wget**:

   ```bash
   # macOS
   brew install wget

   # Linux (Ubuntu/Debian)
   sudo apt-get install wget
   ```

2. **Check release exists**:
   - Visit: <https://github.com/UWA-CITS5206-DMR/react-ui/releases>
   - Verify that releases have the `react-ui-dist.tar.gz` asset

3. **Try manual download**:

   ```bash
   wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
   ```

#### Issue 5: Docker compose fails

**Symptoms**:

```
[ERROR] Docker compose failed
```

**Solutions**:

1. **Check Docker is running**:

   ```bash
   docker ps
   ```

2. **Verify Docker Compose version**:

   ```bash
   docker compose version
   ```

   Ensure version is 2.0 or higher. If using older version, use `docker-compose` instead.

3. **Check for port conflicts**:

   ```bash
   lsof -i :8000
   ```

   If port 8000 is in use, stop the conflicting service or change the port in `compose.yaml`.

4. **View detailed error logs**:

   ```bash
   docker compose up
   ```

   Run without `-d` flag to see detailed error messages.

5. **Check Docker resources**:
   - Ensure Docker has sufficient memory (recommended: 4GB+)
   - Check disk space: `df -h`

#### Issue 6: Migrations fail

**Symptoms**:

```
[ERROR] Migrations failed
django.db.utils.OperationalError: no such table
```

**Solutions**:

1. **Check database file permissions**:

   ```bash
   ls -l dmrserver/data/
   ```

2. **Run migrations manually**:

   ```bash
   docker exec -it dmrserver uv run python manage.py migrate
   ```

3. **Reset database** (WARNING: This deletes all data):

   ```bash
   docker exec -it dmrserver uv run python manage.py migrate --run-syncdb
   ```

4. **Check migration files exist**:

   ```bash
   ls dmrserver/*/migrations/
   ```

#### Issue 7: Container exits immediately

**Symptoms**:

```bash
docker compose ps
# Shows container with "Exited" status
```

**Solutions**:

1. **Check container logs**:

   ```bash
   docker logs dmrserver
   ```

2. **Common issues**:
   - Invalid environment variables
   - Python dependency errors
   - Database connection failures

3. **Test interactively**:

   ```bash
   docker run -it --rm dmr-dmrserver bash
   ```

#### Issue 8: Nginx shows 502 Bad Gateway

**Symptoms**:

Browser shows "502 Bad Gateway" when accessing the application.

**Solutions**:

1. **Check backend container is running**:

   ```bash
   docker compose ps
   ```

2. **Check backend logs**:

   ```bash
   docker logs dmrserver
   ```

3. **Verify network connectivity**:

   ```bash
   docker exec nginx ping -c 3 dmrserver
   ```

4. **Check nginx configuration**:

   ```bash
   docker exec nginx nginx -t
   ```

5. **Restart both containers**:

   ```bash
   docker compose restart
   ```

#### Issue 9: Static files not loading

**Symptoms**:

Web page displays but CSS/images are missing.

**Solutions**:

1. **Manually collect static files**:

   ```bash
   docker exec -it dmrserver uv run python manage.py collectstatic --noinput
   ```

2. **Check static files directory**:

   ```bash
   ls -la dmrserver/data/static/
   ```

3. **Verify nginx volume mounts**:

   ```bash
   docker inspect nginx | grep -A 10 Mounts
   ```

4. **Check nginx logs**:

   ```bash
   tail -f log/nginx/error.log
   ```

#### Issue 10: Script hangs during migration

**Symptoms**:

Script stops responding at "Running migrations..." step.

**Solutions**:

1. **Cancel the script** (Ctrl+C)

2. **Check if migrations are locked**:

   ```bash
   docker exec dmrserver uv run python manage.py showmigrations
   ```

3. **Kill any stuck processes**:

   ```bash
   docker compose restart dmrserver
   ```

4. **Run migrations manually**:

   ```bash
   docker exec -it dmrserver uv run python manage.py migrate
   ```

### Getting Help

If you encounter issues not covered here:

1. **Check container logs**:

   ```bash
   docker compose logs
   ```

2. **Review deployment log** (if using cron):

   ```bash
   tail -f deployment.log
   ```

3. **Consult project documentation**:
   - Backend: <https://github.com/UWA-CITS5206-DMR/dmrserver>
   - Frontend: <https://github.com/UWA-CITS5206-DMR/react-ui>

4. **Create a GitHub issue**:
   - Include error messages
   - Describe steps to reproduce
   - Attach relevant logs

## Best Practices

### Security Recommendations

1. **Change default SECRET_KEY**:

   ```bash
   python -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
   ```

   Copy the output to `SECRET_KEY` in `dmrserver.env`.

2. **Disable DEBUG in production**:

   ```env
   DEBUG=False
   ```

3. **Restrict ALLOWED_HOSTS**:

   ```env
   ALLOWED_HOSTS=yourdomain.com,www.yourdomain.com
   ```

4. **Use HTTPS**:
   - Configure SSL/TLS certificates
   - Update nginx configuration for HTTPS

5. **Secure file permissions**:

   ```bash
   chmod 600 dmrserver.env
   ```

### Backup Recommendations

1. **Regular database backups**:

   ```bash
   docker exec dmrserver cp /app/data/db.sqlite3 /app/data/db.sqlite3.backup
   cp dmrserver/data/db.sqlite3 ~/backups/db-$(date +%Y%m%d).sqlite3
   ```

2. **Backup uploaded files**:

   ```bash
   tar -czf ~/backups/media-$(date +%Y%m%d).tar.gz dmrserver/data/media/
   ```

3. **Backup environment configuration**:

   ```bash
   cp dmrserver.env ~/backups/dmrserver-$(date +%Y%m%d).env
   ```

### Monitoring Recommendations

1. **Monitor Docker resources**:

   ```bash
   docker stats
   ```

2. **Monitor disk usage**:

   ```bash
   du -sh dmrserver/data/
   ```

3. **Monitor logs**:

   ```bash
   tail -f log/nginx/access.log
   tail -f log/nginx/error.log
   ```

4. **Set up log rotation**:
   - Logs are already configured with size limits in `compose.yaml`
   - JSON file driver limits: 1MB per file, maximum 10 files

### Maintenance Schedule

1. **Daily**:
   - Run deployment script (can be automated with cron)
   - Check for critical errors in logs

2. **Weekly**:
   - Review nginx access logs
   - Check disk usage
   - Verify backup integrity

3. **Monthly**:
   - Update Docker images
   - Review and clean old logs
   - Test disaster recovery procedures

## Summary

The `deploy.sh` script provides a robust, automated deployment solution for the DMR system:

- **Simplicity**: Single command deployment (`./deploy.sh`)
- **Intelligence**: Only updates what has changed
- **Safety**: Idempotent operations, clear error handling
- **Efficiency**: Automatic migrations and static file collection

**Key commands to remember**:

```bash
# Deploy or update
./deploy.sh

# Check status
docker compose ps

# View logs
docker logs dmrserver
docker logs nginx

# Restart services
docker compose restart

# Stop services
docker compose down
```

For manual deployment options or more detailed control, see the [Manual Deployment Guide](MANUAL_DEPLOYMENT.md).
