# Manual Deployment Guide

## Overview

This document provides comprehensive instructions for manually deploying the Digital Medical Records (DMR) system. Manual deployment gives you full control over the deployment process and is ideal for:

- **Development environments**: Testing and debugging
- **Custom configurations**: Non-standard setups or specific requirements
- **Learning purposes**: Understanding the deployment architecture
- **Troubleshooting**: When automated deployment encounters issues

The DMR system consists of two main components:

1. **Backend**: Django REST API (`dmrserver`)
2. **Frontend**: React single-page application (`react-ui`)

Both components can be deployed separately or together, giving you flexibility in your deployment strategy.

## Prerequisites

Before beginning manual deployment, ensure your system meets the following requirements.

### System Requirements

- **Operating System**: macOS, Linux, or Windows (with WSL2)
- **RAM**: Minimum 4GB, recommended 8GB+
- **Disk Space**: At least 5GB free space
- **Internet Connection**: Required for downloading dependencies and source code

### Required Software

#### For Docker Deployment (Recommended)

1. **Docker Desktop** (version 20.10 or higher)
   - Download: <https://www.docker.com/products/docker-desktop>
   - Verify: `docker --version`

2. **Docker Compose** (version 2.0 or higher)
   - Usually bundled with Docker Desktop
   - Verify: `docker compose version`

3. **Git** (version 2.20 or higher)
   - macOS: Pre-installed or via `brew install git`
   - Linux: `sudo apt-get install git`
   - Windows: <https://git-scm.com/download/win>
   - Verify: `git --version`

#### For Frontend Development (Building from Source)

4. **Node.js** (version 20 or higher, LTS recommended)
   - Download: <https://nodejs.org/>
   - Verify: `node --version`

5. **npm** (version 8 or higher)
   - Comes with Node.js
   - Verify: `npm --version`

#### Optional Tools

- **wget** or **curl**: For downloading release artifacts
  - macOS: `brew install wget`
  - Linux: `sudo apt-get install wget`
- **tar**: For extracting archives (usually pre-installed)

### Network Access

Ensure you have access to:

- **GitHub**: For cloning repositories and downloading releases
- **Docker Hub**: For pulling official Docker images
- **npm registry**: For installing Node.js packages (if building frontend)

## Part 1: Backend Deployment

The backend is a Django REST API that handles data storage, authentication, and business logic. It runs inside a Docker container for consistency and portability.

### Step 1: Clone the Backend Repository

1. **Create a deployment directory**:

   ```bash
   mkdir -p ~/dmr-deployment
   cd ~/dmr-deployment
   ```

2. **Clone the repository**:

   ```bash
   git clone https://github.com/UWA-CITS5206-DMR/dmrserver.git
   cd dmrserver
   ```

3. **Verify the clone**:

   ```bash
   ls -la
   ```

   You should see files including:
   - `Dockerfile`
   - `manage.py`
   - `pyproject.toml`
   - Various Django app directories (`core/`, `patients/`, `instructors/`, etc.)

4. **Check out a specific version** (optional):

   ```bash
   # List available tags
   git tag

   # Check out a specific version
   git checkout v1.0.0

   # Or stay on the latest main branch
   git checkout main
   ```

### Step 2: Configure Environment Variables

The backend uses environment variables for configuration. You need to create a `.env` file in the backend directory.

1. **Create the environment file**:

   ```bash
   nano .env
   ```

2. **Add the following configuration**:

   ```env
   # Django Settings Configuration
   
   # Secret key for Django - MUST CHANGE IN PRODUCTION!
   SECRET_KEY=your-very-long-random-secret-key-here-change-this-in-production
   
   # Debug mode - Set to False in production
   DEBUG=True
   
   # Allowed hosts - Comma-separated list of allowed hostnames
   # For development: Use * to allow all
   # For production: Specify your domain(s)
   ALLOWED_HOSTS=*
   
   # CSRF trusted origins - Full URLs with scheme
   CSRF_TRUSTED_ORIGINS=http://localhost:8000,http://127.0.0.1:8000
   
   # Database configuration
   # SQLite (default, suitable for development and small deployments)
   DATABASE_URL=sqlite://db.sqlite3
   
   # CORS Configuration
   CORS_ALLOW_CREDENTIALS=True
   
   # For development: Allow all origins
   CORS_ALLOW_ALL_ORIGINS=True
   
   # For production: Specify allowed origins
   # CORS_ALLOW_ALL_ORIGINS=False
   # CORS_ALLOWED_ORIGINS=https://yourdomain.com
   
   # Allowed headers for CORS requests
   CORS_ALLOWED_HEADERS=*
   
   # CORS preflight cache max age in seconds
   CORS_PREFLIGHT_MAX_AGE=86400
   ```

3. **Generate a secure SECRET_KEY** (for production):

   ```bash
   # Using Python
   python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"
   ```

   Copy the output and replace the `SECRET_KEY` value in your `.env` file.

4. **Save and exit** (Ctrl+O, Enter, Ctrl+X for nano).

5. **Secure the file permissions**:

   ```bash
   chmod 600 .env
   ```

### Step 3: Create Docker Compose Configuration

While the repository includes a Dockerfile, you'll need a `compose.yaml` file to orchestrate the services.

1. **Create compose file in the parent directory**:

   ```bash
   cd ~/dmr-deployment
   nano compose.yaml
   ```

2. **Add the following configuration**:

   ```yaml
   version: '3.8'

   services:
     dmrserver:
       build: ./dmrserver
       container_name: dmrserver
       restart: always
       ports:
         - "8000:8000"
       volumes:
         - ./dmrserver/data:/app/data
         - ./dmrserver/.env:/app/.env:ro
       environment:
         - DJANGO_SETTINGS_MODULE=dmr.settings
       healthcheck:
         test: ["CMD", "curl", "-f", "http://localhost:8000/api/"]
         interval: 30s
         timeout: 10s
         retries: 3
         start_period: 40s
   ```

3. **Save and exit**.

### Step 4: Build and Run the Backend Container

1. **Build the Docker image**:

   ```bash
   cd ~/dmr-deployment
   docker compose build dmrserver
   ```

   This process will:
   - Download the Python base image
   - Install the `uv` package manager
   - Install Python dependencies from `pyproject.toml`
   - Copy application code into the container

   **Expected output**:

   ```text
   [+] Building 125.3s (12/12) FINISHED
    => [internal] load build definition from Dockerfile
    => [internal] load .dockerignore
    => [internal] load metadata for docker.io/library/python:3.12-slim
    => [1/7] FROM docker.io/library/python:3.12-slim
    => [2/7] WORKDIR /app
    => [3/7] RUN apt-get update && apt-get install -y curl
    => [4/7] RUN curl -LsSf https://astral.sh/uv/install.sh | sh
    => [5/7] COPY pyproject.toml uv.lock ./
    => [6/7] RUN uv sync --frozen
    => [7/7] COPY . .
    => exporting to image
   ```

2. **Start the container**:

   ```bash
   docker compose up -d dmrserver
   ```

   The `-d` flag runs containers in detached (background) mode.

3. **Verify the container is running**:

   ```bash
   docker compose ps
   ```

   Expected output:

   ```text
   NAME        IMAGE                  STATUS        PORTS
   dmrserver   dmr-deployment-dmrserver   Up 10 seconds   0.0.0.0:8000->8000/tcp
   ```

4. **Check container logs**:

   ```bash
   docker compose logs dmrserver
   ```

   You should see Gunicorn starting up and listening on port 8000.

### Step 5: Run Database Migrations

Django uses migrations to manage database schema changes. After the first deployment or any code update, you need to run migrations.

1. **Apply migrations**:

   ```bash
   docker exec -it dmrserver uv run python manage.py migrate
   ```

   **Expected output**:

   ```text
   Operations to perform:
     Apply all migrations: admin, auth, contenttypes, core, instructors, patients, sessions, student_groups
   Running migrations:
     Applying contenttypes.0001_initial... OK
     Applying auth.0001_initial... OK
     Applying admin.0001_initial... OK
     ...
     Applying student_groups.0008_migrate_blood_test_to_approved_file... OK
   ```

2. **Collect static files**:

   ```bash
   docker exec -it dmrserver uv run python manage.py collectstatic --noinput
   ```

   This gathers all CSS, JavaScript, and image files into a single location for serving.

### Step 6: Create Initial Superuser (Optional)

For administrative access, create a superuser account:

```bash
docker exec -it dmrserver uv run python manage.py createsuperuser
```

Follow the prompts to set username, email, and password.

### Step 7: Verify Backend is Running

1. **Test API endpoint**:

   ```bash
   curl http://localhost:8000/api/
   ```

   You should receive a JSON response with API information.

2. **Access Django admin** (if superuser created):

   Open browser: <http://localhost:8000/admin/>

3. **Check API documentation** (if enabled):

   Open browser: <http://localhost:8000/api/schema/swagger-ui/>

### Backend Deployment Complete! ✅

Your backend is now running and ready to serve API requests.

## Part 2: Frontend Deployment

The frontend is a React single-page application built with Vite. You have two deployment options:

- **Option A**: Download pre-built files from GitHub Releases (Recommended)
- **Option B**: Build from source code using npm

### Option A: Deploy Pre-built Frontend (Recommended)

This method is faster and doesn't require Node.js installation.

#### A1: Download Latest Release

1. **Create frontend directory**:

   ```bash
   mkdir -p ~/dmr-deployment/react-ui
   cd ~/dmr-deployment/react-ui
   ```

2. **Download the latest release**:

   ```bash
   wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
   ```

   Or download a specific version:

   ```bash
   wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/download/v1.2.0/react-ui-dist.tar.gz
   ```

   **Note**: Replace `v1.2.0` with your desired version. Check available releases at:
   <https://github.com/UWA-CITS5206-DMR/react-ui/releases>

3. **Extract the archive**:

   ```bash
   tar -xzf react-ui-dist.tar.gz
   ```

4. **Verify extraction**:

   ```bash
   ls -la
   ```

   You should see:
   - `index.html`
   - `assets/` directory containing JavaScript and CSS files
   - Other static assets

#### A2: Configure Nginx to Serve Frontend

1. **Create nginx directory**:

   ```bash
   mkdir -p ~/dmr-deployment/nginx/conf.d
   cd ~/dmr-deployment/nginx
   ```

2. **Create main nginx configuration**:

   ```bash
   nano nginx.conf
   ```

   Add:

   ```nginx
   user nginx;
   worker_processes auto;
   error_log /var/log/nginx/error.log notice;
   pid /var/run/nginx.pid;

   events {
       worker_connections 1024;
   }

   http {
       include /etc/nginx/mime.types;
       default_type application/octet-stream;

       log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                       '$status $body_bytes_sent "$http_referer" '
                       '"$http_user_agent" "$http_x_forwarded_for"';

       access_log /var/log/nginx/access.log main;

       sendfile on;
       tcp_nopush on;
       keepalive_timeout 65;
       gzip on;

       include /etc/nginx/conf.d/*.conf;
   }
   ```

3. **Create server configuration**:

   ```bash
   nano conf.d/dmr.conf
   ```

   Add:

   ```nginx
   server {
       listen 80;
       server_name localhost;

       # Frontend - React SPA
       location / {
           root /usr/share/nginx/html/react;
           index index.html;
           try_files $uri $uri/ /index.html;
       }

       # Backend API - Reverse proxy to Django
       location /api/ {
           proxy_pass http://dmrserver:8000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
           proxy_set_header X-Forwarded-Proto $scheme;
       }

       # Django admin interface
       location /admin/ {
           proxy_pass http://dmrserver:8000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
           proxy_set_header X-Forwarded-Proto $scheme;
       }

       # Static files from Django
       location /static/ {
           alias /usr/share/nginx/html/dmrserver/static/;
       }

       # Media files (uploads)
       location /media/ {
           alias /usr/share/nginx/html/dmrserver/media/;
       }

       # Gzip compression for better performance
       gzip on;
       gzip_types text/plain text/css application/json application/javascript text/xml application/xml text/javascript;
       gzip_min_length 1000;
   }
   ```

4. **Update compose.yaml** to include nginx:

   ```bash
   cd ~/dmr-deployment
   nano compose.yaml
   ```

   Update to:

   ```yaml
   version: '3.8'

   services:
     dmrserver:
       build: ./dmrserver
       container_name: dmrserver
       restart: always
       expose:
         - "8000"
       volumes:
         - ./dmrserver/data:/app/data
         - ./dmrserver/.env:/app/.env:ro
       environment:
         - DJANGO_SETTINGS_MODULE=dmr.settings

     nginx:
       image: nginx:latest
       container_name: nginx
       restart: always
       depends_on:
         - dmrserver
       ports:
         - "8000:80"
       volumes:
         - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
         - ./nginx/conf.d:/etc/nginx/conf.d:ro
         - ./react-ui:/usr/share/nginx/html/react:ro
         - ./dmrserver/data:/usr/share/nginx/html/dmrserver:ro
         - ./logs/nginx:/var/log/nginx
   ```

5. **Create logs directory**:

   ```bash
   mkdir -p ~/dmr-deployment/logs/nginx
   ```

6. **Start nginx**:

   ```bash
   docker compose up -d nginx
   ```

7. **Verify nginx is running**:

   ```bash
   docker compose ps
   ```

#### A3: Access the Application

Open your browser and navigate to:

- **Frontend Application**: <http://localhost:8000>
- **API Endpoints**: <http://localhost:8000/api/>
- **Django Admin**: <http://localhost:8000/admin/>

### Option B: Build Frontend from Source

This method is ideal for development or when you want to customize the frontend.

#### B1: Clone the Frontend Repository

1. **Navigate to deployment directory**:

   ```bash
   cd ~/dmr-deployment
   ```

2. **Clone the repository**:

   ```bash
   git clone https://github.com/UWA-CITS5206-DMR/react-ui.git
   cd react-ui
   ```

3. **Checkout the correct branch/commit**:

   The current stable version is on a specific commit:

   ```bash
   git checkout 70343b3dc35470f73fcec8e81341a60fe294ada5
   ```

   Or use the latest main branch:

   ```bash
   git checkout main
   ```

#### B2: Install Dependencies

1. **Install Node.js packages**:

   ```bash
   npm install
   ```

   This will install all dependencies listed in `package.json`. The process may take 2-5 minutes depending on your internet speed.

   **Expected output**:

   ```text
   added 1234 packages, and audited 1235 packages in 2m

   123 packages are looking for funding
     run `npm fund` for details

   found 0 vulnerabilities
   ```

2. **Verify installation**:

   ```bash
   npm list --depth=0
   ```

#### B3: Configure Environment Variables

1. **Copy the example environment file**:

   ```bash
   cp .env.example .env
   ```

2. **Edit the environment file**:

   ```bash
   nano .env
   ```

3. **Update the API base URL**:

   ```env
   VITE_API_BASE_URL=http://localhost:8000
   ```

   **Important Notes**:
   - For development with separate backend/frontend: Use `http://localhost:8000`
   - For production with nginx: Use your production domain
   - Vite embeds this value at build time, so rebuild after changing

4. **Save and exit**.

#### B4: Development Mode (Optional)

For development with hot-reload:

1. **Start the development server**:

   ```bash
   npm run dev
   ```

2. **Access the application**:

   Open browser: <http://localhost:5173>

   The Vite dev server provides:
   - Hot Module Replacement (HMR)
   - Fast refresh
   - TypeScript type checking
   - Better error messages

3. **Stop development server** when done (Ctrl+C).

#### B5: Build for Production

1. **Run the build command**:

   ```bash
   npm run build
   ```

   This command:
   - Runs TypeScript type checking
   - Bundles all code with Vite
   - Optimizes assets (minification, tree-shaking)
   - Generates production-ready files

   **Expected output**:

   ```text
   vite v5.x.x building for production...
   ✓ 1234 modules transformed.
   dist/index.html                    0.45 kB │ gzip:  0.30 kB
   dist/assets/index-abc123.css       125.67 kB │ gzip: 23.45 kB
   dist/assets/index-def456.js        456.78 kB │ gzip: 145.23 kB
   ✓ built in 12.34s
   ```

2. **Verify build output**:

   ```bash
   ls -la dist/
   ```

   You should see:
   - `index.html`
   - `assets/` directory with hashed filenames
   - Other static assets

#### B6: Deploy Built Files

1. **Copy build files to deployment location**:

   ```bash
   mkdir -p ~/dmr-deployment/react-ui
   cp -r dist/* ~/dmr-deployment/react-ui/
   ```

2. **Follow steps A2-A3 above** to configure nginx and access the application.

#### B7: Preview Build Locally (Optional)

Before deploying, you can preview the production build:

```bash
npm run preview
```

This starts a local server (typically on port 4173) serving the built files.

### Frontend Deployment Complete

Your frontend is now deployed and communicating with the backend API.

## Configuration and Customization

### Backend Configuration

#### Database Options

**SQLite (Default)**:

```env
DATABASE_URL=sqlite://db.sqlite3
```

Suitable for development and small deployments. Data stored in `dmrserver/data/db.sqlite3`.

**PostgreSQL (Recommended for Production)**:

```env
DATABASE_URL=postgresql://username:password@localhost:5432/dmrdb
```

Requires a PostgreSQL server running separately.

#### CORS Configuration

For production with a specific domain:

```env
CORS_ALLOW_ALL_ORIGINS=False
CORS_ALLOWED_ORIGINS=https://yourdomain.com,https://www.yourdomain.com
```

#### Security Settings

For production environments:

```env
DEBUG=False
SECRET_KEY=<generate-a-long-random-key>
ALLOWED_HOSTS=yourdomain.com,www.yourdomain.com
CSRF_TRUSTED_ORIGINS=https://yourdomain.com,https://www.yourdomain.com
```

### Frontend Configuration

#### API Endpoint

Update `.env` before building:

```env
VITE_API_BASE_URL=https://api.yourdomain.com
```

#### Build Customization

Edit `vite.config.ts` to customize:

- Base path
- Build output directory
- Asset optimization
- Plugin configuration

### Nginx Configuration

#### HTTPS Configuration

For production with SSL/TLS:

```nginx
server {
    listen 443 ssl http2;
    server_name yourdomain.com;

    ssl_certificate /path/to/certificate.crt;
    ssl_certificate_key /path/to/private.key;

    # SSL configuration
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    # Rest of configuration...
}

# Redirect HTTP to HTTPS
server {
    listen 80;
    server_name yourdomain.com;
    return 301 https://$server_name$request_uri;
}
```

#### Performance Tuning

Add to nginx configuration:

```nginx
# Enable gzip compression
gzip on;
gzip_vary on;
gzip_min_length 1024;
gzip_types text/plain text/css application/json application/javascript text/xml application/xml text/javascript;

# Browser caching for static assets
location ~* \.(jpg|jpeg|png|gif|ico|css|js|svg|woff|woff2|ttf|eot)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
}

# Security headers
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
```

## Troubleshooting

### Backend Issues

#### Issue: Container Won't Start

**Check logs**:

```bash
docker compose logs dmrserver
```

**Common causes**:

- Invalid environment variables in `.env`
- Database connection errors
- Port 8000 already in use
- Missing dependencies

**Solutions**:

```bash
# Check port usage
lsof -i :8000

# Rebuild container
docker compose build --no-cache dmrserver

# Start with logs visible
docker compose up dmrserver
```

#### Issue: Database Errors

**Symptoms**: "no such table" or "database is locked"

**Solutions**:

```bash
# Run migrations
docker exec -it dmrserver uv run python manage.py migrate

# Check database file permissions
ls -la dmrserver/data/db.sqlite3

# Reset database (WARNING: Deletes all data)
rm dmrserver/data/db.sqlite3
docker exec -it dmrserver uv run python manage.py migrate
```

#### Issue: Static Files Not Found

**Symptoms**: Admin page has no styling

**Solutions**:

```bash
# Collect static files
docker exec -it dmrserver uv run python manage.py collectstatic --noinput

# Verify files exist
ls -la dmrserver/data/static/

# Check nginx volume mounts
docker inspect nginx | grep -A 5 Mounts
```

### Frontend Issues

#### Issue: npm install Fails

**Common causes**:

- Node.js version incompatible
- Network issues
- Corrupted package-lock.json

**Solutions**:

```bash
# Check Node.js version
node --version  # Should be v20+

# Clean install
rm -rf node_modules package-lock.json
npm install

# Use different registry if network issues
npm install --registry=https://registry.npmmirror.com
```

#### Issue: Build Fails

**Check for TypeScript errors**:

```bash
npm run check
```

**Common causes**:

- TypeScript type errors
- Missing dependencies
- Insufficient memory

**Solutions**:

```bash
# Clear cache
rm -rf dist .vite

# Rebuild
npm run build

# Increase Node memory (if needed)
NODE_OPTIONS=--max_old_space_size=4096 npm run build
```

#### Issue: API Calls Fail (CORS)

**Symptoms**: Console shows CORS errors

**Solutions**:

1. **Check backend CORS settings** in `.env`:

   ```env
   CORS_ALLOW_ALL_ORIGINS=True
   CORS_ALLOWED_HEADERS=*
   ```

2. **Verify API base URL** in frontend `.env`:

   ```env
   VITE_API_BASE_URL=http://localhost:8000
   ```

3. **Rebuild frontend** after changing environment:

   ```bash
   npm run build
   ```

4. **Check backend logs**:

   ```bash
   docker logs dmrserver
   ```

### Nginx Issues

#### Issue: 502 Bad Gateway

**Symptoms**: Browser shows "502 Bad Gateway"

**Solutions**:

```bash
# Check backend is running
docker compose ps

# Test backend directly
curl http://localhost:8000/api/

# Check nginx can reach backend
docker exec nginx ping -c 3 dmrserver

# Verify nginx configuration
docker exec nginx nginx -t

# Restart services
docker compose restart
```

#### Issue: 404 for Frontend Routes

**Symptoms**: Refreshing a page shows 404

**Cause**: SPA routing not configured

**Solution**: Ensure nginx configuration includes:

```nginx
location / {
    root /usr/share/nginx/html/react;
    index index.html;
    try_files $uri $uri/ /index.html;  # This line is critical
}
```

#### Issue: Nginx Won't Start

**Check configuration syntax**:

```bash
docker exec nginx nginx -t
```

**Check logs**:

```bash
docker compose logs nginx
```

**Common causes**:

- Syntax errors in configuration files
- Invalid file paths in volume mounts
- Port conflicts

### Docker Issues

#### Issue: Permission Denied

**Symptoms**: Cannot access files in volumes

**Solutions**:

```bash
# Check file ownership
ls -la dmrserver/data/

# Fix ownership (Linux)
sudo chown -R $(whoami):$(whoami) dmrserver/data/

# On macOS, Docker handles permissions automatically
```

#### Issue: Out of Disk Space

**Check disk usage**:

```bash
docker system df
```

**Clean up**:

```bash
# Remove unused containers, networks, images
docker system prune -a

# Remove specific unused images
docker images
docker rmi <image-id>
```

#### Issue: Network Errors

**Symptoms**: Containers can't communicate

**Solutions**:

```bash
# Check network
docker network ls

# Recreate network
docker compose down
docker compose up -d

# Check container connectivity
docker exec nginx ping dmrserver
```

## Maintenance and Updates

### Updating the Backend

1. **Backup database**:

   ```bash
   cp dmrserver/data/db.sqlite3 dmrserver/data/db.sqlite3.backup
   ```

2. **Pull latest code**:

   ```bash
   cd ~/dmr-deployment/dmrserver
   git pull origin main
   ```

3. **Rebuild container**:

   ```bash
   cd ~/dmr-deployment
   docker compose build dmrserver
   docker compose up -d dmrserver
   ```

4. **Run migrations**:

   ```bash
   docker exec -it dmrserver uv run python manage.py migrate
   docker exec -it dmrserver uv run python manage.py collectstatic --noinput
   ```

### Updating the Frontend

#### Using Pre-built Releases:

```bash
cd ~/dmr-deployment/react-ui
wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
tar -xzf react-ui-dist.tar.gz
docker compose restart nginx
```

#### Building from Source:

```bash
cd ~/dmr-deployment/react-ui
git pull origin main
npm install
npm run build
cp -r dist/* ~/dmr-deployment/react-ui/
docker compose restart nginx
```

### Backup Strategy

#### Automated Backup Script

Create `backup.sh`:

```bash
#!/bin/bash

BACKUP_DIR=~/dmr-backups
DATE=$(date +%Y%m%d-%H%M%S)
DEPLOYMENT_DIR=~/dmr-deployment

mkdir -p "$BACKUP_DIR"

# Backup database
cp "$DEPLOYMENT_DIR/dmrserver/data/db.sqlite3" "$BACKUP_DIR/db-$DATE.sqlite3"

# Backup media files
tar -czf "$BACKUP_DIR/media-$DATE.tar.gz" -C "$DEPLOYMENT_DIR/dmrserver/data" media/

# Backup environment configuration
cp "$DEPLOYMENT_DIR/dmrserver/.env" "$BACKUP_DIR/env-$DATE.backup"

# Remove backups older than 30 days
find "$BACKUP_DIR" -name "*.sqlite3" -mtime +30 -delete
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +30 -delete

echo "Backup completed: $DATE"
```

Make executable and run:

```bash
chmod +x backup.sh
./backup.sh
```

#### Schedule with Cron

```bash
crontab -e
```

Add:

```cron
# Daily backup at 2 AM
0 2 * * * /path/to/backup.sh >> /path/to/backup.log 2>&1
```

### Monitoring

#### Check Container Health

```bash
# View all containers
docker compose ps

# View resource usage
docker stats

# View logs
docker compose logs -f --tail=100
```

#### Monitor Logs

```bash
# Backend logs
tail -f dmrserver/data/logs/django.log

# Nginx access logs
tail -f logs/nginx/access.log

# Nginx error logs
tail -f logs/nginx/error.log
```

#### Disk Usage Monitoring

```bash
# Check database size
du -sh dmrserver/data/db.sqlite3

# Check media files
du -sh dmrserver/data/media/

# Check Docker usage
docker system df
```

## Production Deployment Checklist

Before deploying to production, verify:

### Security

- [ ] Changed `SECRET_KEY` to a strong random value
- [ ] Set `DEBUG=False`
- [ ] Configured `ALLOWED_HOSTS` with specific domains
- [ ] Configured `CORS_ALLOWED_ORIGINS` with specific domains
- [ ] Set up HTTPS/SSL certificates
- [ ] Secured `.env` file permissions (`chmod 600`)
- [ ] Configured firewall rules
- [ ] Set up fail2ban or similar intrusion prevention

### Performance

- [ ] Using PostgreSQL instead of SQLite (recommended)
- [ ] Configured nginx caching
- [ ] Enabled gzip compression
- [ ] Set up CDN for static assets (optional)
- [ ] Configured appropriate worker counts in Gunicorn

### Reliability

- [ ] Set up automated backups
- [ ] Configured log rotation
- [ ] Set up monitoring and alerting
- [ ] Documented rollback procedures
- [ ] Tested disaster recovery process

### Docker

- [ ] Configured restart policies (`restart: always`)
- [ ] Set up health checks
- [ ] Limited container resources if needed
- [ ] Configured log rotation for containers

## Summary

This guide covered manual deployment of the DMR system:

### Key Commands Summary

**Backend Deployment**:

```bash
# Clone and configure
git clone https://github.com/UWA-CITS5206-DMR/dmrserver.git
cd dmrserver
nano .env

# Build and run
docker compose up -d dmrserver

# Migrate database
docker exec -it dmrserver uv run python manage.py migrate
docker exec -it dmrserver uv run python manage.py collectstatic --noinput
```

**Frontend Deployment (Pre-built)**:

```bash
# Download and extract
wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
tar -xzf react-ui-dist.tar.gz

# Configure nginx and start
docker compose up -d nginx
```

**Frontend Deployment (Build from Source)**:

```bash
# Clone and configure
git clone https://github.com/UWA-CITS5206-DMR/react-ui.git
cd react-ui
cp .env.example .env
nano .env

# Build
npm install
npm run build
```

### Next Steps

- For automated deployments, see the [Automated Deployment Guide](AUTOMATED_DEPLOYMENT.md)
- Review the project documentation:
  - Backend: <https://github.com/UWA-CITS5206-DMR/dmrserver>
  - Frontend: <https://github.com/UWA-CITS5206-DMR/react-ui>
- Join the development community and contribute!

### Getting Help

If you encounter issues:

1. Check this troubleshooting section
2. Review container logs: `docker compose logs`
3. Consult project README files
4. Create an issue on GitHub with:
   - Detailed error messages
   - Steps to reproduce
   - System information
   - Relevant log excerpts

---

**Happy Deploying!** 🚀
