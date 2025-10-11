# Manual Deployment Guide

## Overview

This guide covers manual deployment of the Digital Medical Records (DMR) system. Use manual deployment when you need more control over the process or want to build from source.

**When to use manual deployment:**

- Custom configuration requirements
- Building frontend from source
- Development and testing
- Learning the deployment architecture

**For automated deployment, see:** [AUTOMATED_DEPLOYMENT.md](./AUTOMATED_DEPLOYMENT.md)

## Prerequisites

- **Docker Desktop** (20.10+) - [Installation](https://docs.docker.com/get-docker/)
- **Docker Compose** (2.0+)
- **Git** (2.20+)
- **Node.js** (20+) and **npm** (8+) - Only if building frontend from source

## Architecture Overview

The DMR system consists of:

1. **Backend (dmrserver):** Django REST API
2. **Frontend (react-ui):** React SPA
3. **Nginx:** Web server and reverse proxy
4. **Docker:** Containerization platform

This repository (`deploy`) provides:

- `compose.yaml` - Docker Compose configuration
- `nginx/` - Nginx configuration
- `dmrserver.env` - Backend environment variables
- Directory structure for code placement

## Quick Start

### Step 1: Clone This Repository

```bash
git clone https://github.com/UWA-CITS5206-DMR/deploy
cd deploy
```

### Step 2: Get Backend Code

```bash
git clone https://github.com/UWA-CITS5206-DMR/dmrserver
```

> For backend build details and development setup, see [dmrserver README](https://github.com/UWA-CITS5206-DMR/dmrserver#quick-start)

### Step 3: Get Frontend Code

You have two options for the frontend:

#### Option A: Download Pre-built Release (Recommended)

Download the latest pre-built frontend from GitHub releases:

```bash
mkdir -p react/public
cd react/public
wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
tar -xzf react-ui-dist.tar.gz --strip-components=1
rm react-ui-dist.tar.gz
cd ../..
```

#### Option B: Build from Source

If you want to build the frontend yourself:

```bash
# Clone frontend repository
git clone https://github.com/UWA-CITS5206-DMR/react-ui
cd react-ui

# Install dependencies and build
npm install
npm run build

# Copy build to deployment location
mkdir -p ../react/public
cp -r dist/public/* ../react/public/
cd ..
```

> For detailed frontend build instructions and configuration, see [react-ui README](https://github.com/UWA-CITS5206-DMR/react-ui#quick-start)

### Step 4: Configure Environment

```bash
cp dmrserver.env.example dmrserver.env
nano dmrserver.env  # Edit as needed
```

> For environment variable details, see [dmrserver README](https://github.com/UWA-CITS5206-DMR/dmrserver#environment-configuration)

### Step 5: Start Services

```bash
docker compose up -d --build
```

### Step 6: Run Migrations

```bash
docker exec dmrserver uv run python manage.py migrate
docker exec dmrserver uv run python manage.py collectstatic --noinput
```

### Step 7: Access the Application

Open `http://localhost:8000`

## Deployment Structure

After setup, your directory structure should look like:

```plain
deploy/
├── compose.yaml              # Docker configuration
├── dmrserver.env            # Backend environment
├── deploy.sh                # Automated deployment script (optional)
├── nginx/                   # Nginx configuration
│   ├── nginx.conf
│   ├── conf.d/
│   └── default.d/
├── dmrserver/              # Backend code (cloned)
│   ├── Dockerfile
│   ├── manage.py
│   ├── pyproject.toml
│   └── data/               # Created by Docker
│       ├── db.sqlite3
│       ├── media/
│       └── static/
└── react/
    └── public/             # Frontend build
        ├── index.html
        └── assets/
```

## Configuration

### Backend Environment Variables

Edit `dmrserver.env` for configuration. Key variables:

- `SECRET_KEY` - Django secret key (MUST change for production)
- `DEBUG` - Set to `False` in production
- `ALLOWED_HOSTS` - Your domain names
- `CSRF_TRUSTED_ORIGINS` - Full URLs with scheme
- `DATABASE_URL` - Database connection (default: SQLite)

**For complete environment variable documentation**, see the [dmrserver README](https://github.com/UWA-CITS5206-DMR/dmrserver#environment-configuration)

### Frontend Environment Variables

The frontend is built with environment variables embedded at build time. If building from source:

```bash
# In react-ui directory
cp .env.example .env
nano .env  # Edit VITE_API_BASE_URL
npm run build
```

**For complete frontend configuration**, see the [react-ui README](https://github.com/UWA-CITS5206-DMR/react-ui#installation)

## Docker Compose Services

The `compose.yaml` defines two services:

### dmrserver (Backend)

- Builds from `./dmrserver/Dockerfile`
- Runs Django with uv and Gunicorn
- Exposes port 8000 internally
- Volumes:
  - `./dmrserver/data:/app/data` - Database and uploads
  - `./dmrserver.env:/app/.env` - Environment config

### dmrnginx (Web Server)

- Uses `nginx:latest` image
- Exposes port 8000 to host
- Serves frontend and proxies API to backend
- Volumes:
  - `./nginx/nginx.conf:/etc/nginx/nginx.conf` - Config
  - `./react/public:/usr/share/nginx/html/react` - Frontend
  - `./dmrserver/data:/usr/share/nginx/html/dmrserver` - Static files
  - `./log/nginx:/var/log/nginx` - Logs

## Common Operations

### Start Services

```bash
# Start all services
docker compose up -d

# Start with rebuild
docker compose up -d --build

# View logs
docker compose logs -f
```

### Stop Services

```bash
# Stop services
docker compose down

# Stop and remove volumes (WARNING: deletes data)
docker compose down -v
```

### Update Backend

```bash
cd dmrserver
git pull origin main
cd ..
docker compose up -d --build dmrserver
docker exec dmrserver uv run python manage.py migrate
docker exec dmrserver uv run python manage.py collectstatic --noinput
```

### Update Frontend

You have two options depending on how you deployed the frontend:

#### Option A: Download new release (if you used pre-built release)

```bash
cd react/public
wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
tar -xzf react-ui-dist.tar.gz --strip-components=1
rm react-ui-dist.tar.gz
cd ../..
docker compose restart dmrnginx
```

#### Option B: Rebuild from source (if you built from source)

```bash
cd react-ui
git pull origin main
npm install
npm run build
cp -r dist/public/* ../react/public/
cd ..
docker compose restart dmrnginx
```

### Database Operations

```bash
# Run migrations
docker exec dmrserver uv run python manage.py migrate

# Create superuser
docker exec -it dmrserver uv run python manage.py createsuperuser

# Database shell
docker exec -it dmrserver uv run python manage.py dbshell

# Backup database
docker exec dmrserver cp /app/data/db.sqlite3 /app/data/db.sqlite3.backup
cp dmrserver/data/db.sqlite3 ~/backups/db-$(date +%Y%m%d).sqlite3
```

### Check Status

```bash
# Container status
docker compose ps

# Container logs
docker logs dmrserver --tail 50
docker logs dmrnginx --tail 50

# Backend health
curl http://localhost:8000/api/

# Nginx access logs
tail -f log/nginx/access.log
```

## Development Setup

For local development without Docker:

- **Backend Development:** See [dmrserver README](https://github.com/UWA-CITS5206-DMR/dmrserver#quick-start) for Python environment setup, running development server, migrations, and testing

- **Frontend Development:** See [react-ui README](https://github.com/UWA-CITS5206-DMR/react-ui#development) for Node.js setup, development server with hot reload, building, and testing

## Troubleshooting

### Containers Won't Start

```bash
# Check detailed logs
docker compose up

# Check specific container
docker logs dmrserver
docker logs dmrnginx

# Rebuild from scratch
docker compose down
docker compose up -d --build
```

### Port Conflicts

If port 8000 is already in use:

```bash
# Find what's using the port
lsof -i :8000

# Kill the process or change port in compose.yaml
```

### Database Errors

```bash
# Reset database (WARNING: deletes all data)
rm dmrserver/data/db.sqlite3
docker exec dmrserver uv run python manage.py migrate
docker exec -it dmrserver uv run python manage.py createsuperuser
```

### Static Files Not Loading

```bash
# Collect static files
docker exec dmrserver uv run python manage.py collectstatic --noinput

# Check permissions
ls -la dmrserver/data/static/

# Restart nginx
docker compose restart dmrnginx
```

For more detailed troubleshooting, see [TROUBLESHOOTING.md](./TROUBLESHOOTING.md)

## Next Steps

- **Automated Deployment:** Switch to [automated deployment](./AUTOMATED_DEPLOYMENT.md) for easier updates
- **Backend Details:** See [dmrserver repository](https://github.com/UWA-CITS5206-DMR/dmrserver) for backend development
- **Frontend Details:** See [react-ui repository](https://github.com/UWA-CITS5206-DMR/react-ui) for frontend development
- **Production:** For production deployment, ensure proper security configuration (SECRET_KEY, DEBUG=False, ALLOWED_HOSTS, HTTPS)

## Key Differences from Automated Deployment

| Aspect | Manual | Automated (`deploy.sh`) |
|--------|--------|------------------------|
| Update Check | Manual git pull | Automatic |
| Frontend Download | Manual | Automatic |
| Docker Rebuild | Manual commands | Automatic |
| Migrations | Manual execution | Automatic |
| Control | Full control | Convenience |
| Best For | Development, custom setups | Production, regular updates |

**Recommendation:** Use manual deployment to understand the system, then switch to automated deployment for production.
