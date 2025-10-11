# DMR Deployment

This repository contains deployment configurations and scripts for the Digital Medical Records (DMR) system, a web-based simulation platform for medical education at UWA.

## System Components

- **Backend**: Django REST API ([dmrserver](https://github.com/UWA-CITS5206-DMR/dmrserver))
- **Frontend**: React SPA ([react-ui](https://github.com/UWA-CITS5206-DMR/react-ui))
- **Infrastructure**: Docker + nginx

## Documentation

We provide two comprehensive deployment guides:

### [Automated Deployment Guide](docs/AUTOMATED_DEPLOYMENT.md)

**Recommended for most users** - Deploy with a single command using the `deploy.sh` script.

- Automatic update checking for backend and frontend
- One-command deployment and updates
- Built-in database migrations
- Detailed troubleshooting guide

**Quick start**:

```bash
chmod +x deploy.sh
./deploy.sh
```

### [Manual Deployment Guide](docs/MANUAL_DEPLOYMENT.md)

**For developers and custom setups** - Full control over the deployment process.

- Step-by-step backend deployment instructions
- Two frontend deployment options:
  - Download pre-built releases
  - Build from source with npm
- Comprehensive configuration guide
- Production deployment checklist

## Prerequisites

- **Docker Desktop** (version 20.10+)
- **Docker Compose** (version 2.0+)
- **Git** (version 2.20+)
- **wget** (for frontend downloads)

See the documentation guides for detailed requirements.

## Quick Start (Automated)

1. **Configure environment variables**:

   ```bash
   nano dmrserver.env
   ```

   Update `SECRET_KEY`, `ALLOWED_HOSTS`, and other settings as needed.

2. **Make script executable**:

   ```bash
   chmod +x deploy.sh
   ```

3. **Deploy**:

   ```bash
   ./deploy.sh
   ```

4. **Verify**:

   ```bash
   docker compose ps
   ```

5. **Access application**: Open <http://localhost:8000>

## Key Files

- **`deploy.sh`** - Automated deployment script
- **`compose.yaml`** - Docker service definitions
- **`dmrserver.env`** - Django environment configuration
- **`nginx/`** - Web server and reverse proxy configuration

## Maintenance

### Check for Updates

```bash
./deploy.sh
```

The script automatically checks both repositories for updates.

### View Logs

```bash
# All services
docker compose logs

# Backend only
docker logs dmrserver

# Nginx only
docker logs nginx
```

### Restart Services

```bash
docker compose restart
```

### Stop Services

```bash
docker compose down
```

## Troubleshooting

For detailed troubleshooting, see:

- [Automated Deployment Troubleshooting](docs/AUTOMATED_DEPLOYMENT.md#troubleshooting)
- [Manual Deployment Troubleshooting](docs/MANUAL_DEPLOYMENT.md#troubleshooting)

**Common quick fixes**:

```bash
# Rebuild containers
docker compose build --no-cache
docker compose up -d

# Run migrations
docker exec -it dmrserver uv run python manage.py migrate

# Collect static files
docker exec -it dmrserver uv run python manage.py collectstatic --noinput
```

## Production Deployment

For production environments:

1. **Update security settings** in `dmrserver.env`:
   - Set `DEBUG=False`
   - Change `SECRET_KEY` to a secure random value
   - Restrict `ALLOWED_HOSTS` to your domain
   - Configure CORS properly

2. **Set up HTTPS/SSL** - See [Manual Deployment Guide](docs/MANUAL_DEPLOYMENT.md#https-configuration)

3. **Configure backups** - See [Automated Deployment Guide](docs/AUTOMATED_DEPLOYMENT.md#backup-recommendations)

4. **Review the production checklist** - See [Manual Deployment Guide](docs/MANUAL_DEPLOYMENT.md#production-deployment-checklist)

## Getting Help

- **Automated Deployment Issues**: See [AUTOMATED_DEPLOYMENT.md](docs/AUTOMATED_DEPLOYMENT.md)
- **Manual Deployment Issues**: See [MANUAL_DEPLOYMENT.md](docs/MANUAL_DEPLOYMENT.md)
- **Backend Issues**: <https://github.com/UWA-CITS5206-DMR/dmrserver>
- **Frontend Issues**: <https://github.com/UWA-CITS5206-DMR/react-ui>

## Related Repositories

- **Backend**: <https://github.com/UWA-CITS5206-DMR/dmrserver>
- **Frontend**: <https://github.com/UWA-CITS5206-DMR/react-ui>

---

**Quick Links**: [Automated Guide](docs/AUTOMATED_DEPLOYMENT.md) | [Manual Guide](docs/MANUAL_DEPLOYMENT.md) | [Backend Repo](https://github.com/UWA-CITS5206-DMR/dmrserver) | [Frontend Repo](https://github.com/UWA-CITS5206-DMR/react-ui)
