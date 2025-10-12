# Troubleshooting Guide

## Overview

This guide helps you diagnose and fix common issues with the DMR deployment system. Issues are organized by category for quick reference.

**Quick Links:**

- [Automated Deployment Issues](#automated-deployment-issues)
- [Docker Issues](#docker-issues)
- [Database Issues](#database-issues)
- [Network Issues](#network-issues)
- [Frontend Issues](#frontend-issues)
- [Backend Issues](#backend-issues)

## General Troubleshooting Steps

When encountering any issue:

1. **Check status:** `./deploy.sh status` or `docker compose ps`
2. **Check logs:** `docker logs dmrserver` and `docker logs dmrnginx`
3. **Try rebuild:** `./deploy.sh rebuild` for a clean start
4. **Check environment file:** Ensure `dmrserver.env` exists and is configured correctly

## Automated Deployment Issues

### Deploy Script Permission Denied

**Symptom:**

```bash
bash: ./deploy.sh: Permission denied
```

**Solution:**

```bash
chmod +x deploy.sh
./deploy.sh
```

---

### Script Fails to Clone Backend

**Symptom:**

```plain
[ERROR] Failed to clone backend repository
fatal: unable to access 'https://github.com/...'
```

**Causes & Solutions:**

1. **No internet connection:**

   ```bash
   ping github.com
   ```

2. **Git not installed:**

   ```bash
   git --version
   # If not installed:
   # macOS: xcode-select --install
   # Linux: sudo apt-get install git
   ```

3. **Repository URL changed:** Check if repository still exists at the URL

---

### Frontend Download Fails

**Symptom:**

```plain
[ERROR] Failed to download frontend
[ERROR] Failed to fetch latest frontend version
```

**Causes & Solutions:**

1. **wget/curl not available:**

   ```bash
   # Check which is available
   wget --version
   curl --version
   
   # Install wget (macOS)
   brew install wget
   
   # Install wget (Linux)
   sudo apt-get install wget
   ```

2. **No frontend releases:** Visit [react-ui releases](https://github.com/UWA-CITS5206-DMR/react-ui/releases) to verify releases exist

3. **GitHub API rate limit:** Wait 1 hour or authenticate with GitHub token

4. **Manual workaround:**

   ```bash
   mkdir -p react/dist
   cd react/dist
   wget https://github.com/UWA-CITS5206-DMR/react-ui/releases/latest/download/react-ui-dist.tar.gz
   tar -xzf react-ui-dist.tar.gz --strip-components=1
   rm react-ui-dist.tar.gz
   cd ../..
   ```

---

### Environment File Missing

**Symptom:**

```text
[ERROR] Environment file not found: dmrserver.env
[INFO] Please create the environment file first
```

**Solution:**

```bash
# Copy example file and configure
cp dmrserver.env.example dmrserver.env
nano dmrserver.env  # Edit settings as needed

# Required settings include:
# - SECRET_KEY
# - DEBUG
# - ALLOWED_HOSTS
# - CSRF_TRUSTED_ORIGINS
```

---

### Uncommitted Changes Warning

**Symptom:**

```text
[WARN] Backend has uncommitted changes
```

**Solutions:**

1. **Commit changes:**

   ```bash
   cd dmrserver
   git add .
   git commit -m "Local changes"
   cd ..
   ```

2. **Stash changes:**

   ```bash
   cd dmrserver
   git stash
   cd ..
   ```

3. **Force update (skip confirmation):**

   ```bash
   ./deploy.sh update --force
   ```

---

### Deployment Hangs During Migration

**Symptom:**

Script stops responding at migration step.

**Solutions:**

1. **Cancel and check container:**

   ```bash
   # Press Ctrl+C
   docker logs dmrserver
   ```

2. **Restart container:**

   ```bash
   docker compose restart dmrserver
   ```

3. **Run migration manually:**

   ```bash
   docker exec dmrserver uv run python manage.py migrate
   ```

4. **Use skip-migrations option:**

   ```bash
   ./deploy.sh update --skip-migrations
   # Then run migrations manually later
   ```

## Docker Issues

### Docker Daemon Not Running

**Symptom:**

```plain
[ERROR] Docker daemon is not running
Cannot connect to the Docker daemon
```

**Solutions:**

1. **Start Docker Desktop** (macOS/Windows)

2. **Start Docker service** (Linux):

   ```bash
   sudo systemctl start docker
   sudo systemctl enable docker  # Auto-start on boot
   ```

3. **Verify Docker is running:**

   ```bash
   docker info
   ```

---

### Docker Compose Version Too Old

**Symptom:**

```plain
docker-compose: command not found
# or
docker compose: unknown command
```

**Solutions:**

1. **Check version:**

   ```bash
   docker compose version
   ```

2. **Update Docker Desktop** to latest version (includes Compose V2)

3. **Use legacy command** (temporary workaround):

   ```bash
   docker-compose up -d --build
   ```

---

### Port Already in Use

**Symptom:**

```plain
Error response from daemon: driver failed programming external connectivity
Bind for 0.0.0.0:8000 failed: port is already allocated
```

**Solutions:**

1. **Find what's using the port:**

   ```bash
   # macOS/Linux
   lsof -i :8000
   
   # Kill the process
   kill -9 <PID>
   ```

2. **Change port in compose.yaml:**

   ```yaml
   services:
     dmrnginx:
       ports:
         - "8080:8000"  # Changed from 8000:8000
   ```

3. **Stop conflicting service:**

   ```bash
   # If another DMR instance is running
   docker compose down
   ```

---

### Container Exits Immediately

**Symptom:**

```bash
docker compose ps
# Shows container with "Exited (1)" status
```

**Solutions:**

1. **Check logs for error:**

   ```bash
   docker logs dmrserver
   docker logs dmrnginx
   ```

2. **Common backend issues:**
   - Invalid environment variables in `dmrserver.env`
   - Missing dependencies
   - Database connection failure

3. **Test container interactively:**

   ```bash
   docker run -it --rm --entrypoint /bin/bash dmr-dmrserver
   ```

4. **Rebuild container:**

   ```bash
   docker compose down
   docker compose up -d --build
   ```

---

### Insufficient Docker Resources

**Symptom:**

```plain
Error: build failed: OutOfMemory
Container killed due to OOM
```

**Solutions:**

1. **Increase Docker memory** (Docker Desktop → Preferences → Resources)
   - Recommended: 4GB minimum, 8GB preferred

2. **Check available disk space:**

   ```bash
   df -h
   ```

3. **Clean up Docker:**

   ```bash
   # Remove unused containers, images, volumes
   docker system prune -a --volumes
   
   # Warning: This removes everything not currently in use
   ```

---

### Container Can't Connect to Each Other

**Symptom:**

```plain
502 Bad Gateway
nginx: connect() failed (113: No route to host)
```

**Solutions:**

1. **Verify both containers are running:**

   ```bash
   docker compose ps
   ```

2. **Check Docker network:**

   ```bash
   docker network ls
   docker network inspect dmr_default
   ```

3. **Test connectivity:**

   ```bash
   docker exec dmrnginx ping dmrserver
   ```

4. **Restart services:**

   ```bash
   docker compose restart
   ```

5. **Recreate network:**

   ```bash
   docker compose down
   docker compose up -d
   ```

## Database Issues

### Database Migration Fails

**Symptom:**

```plain
django.db.utils.OperationalError: no such table: django_migrations
django.db.utils.IntegrityError: ...
```

**Solutions:**

1. **Run migrations manually:**

   ```bash
   docker exec dmrserver uv run python manage.py migrate
   ```

2. **Check migration files exist:**

   ```bash
   docker exec dmrserver ls -R */migrations/
   ```

3. **Reset database (WARNING: deletes all data):**

   ```bash
   # Backup first!
   docker exec dmrserver cp /app/data/db.sqlite3 /app/data/db.sqlite3.backup
   
   # Remove database
   rm dmrserver/data/db.sqlite3
   
   # Run migrations
   docker exec dmrserver uv run python manage.py migrate
   
   # Create superuser
   docker exec -it dmrserver uv run python manage.py createsuperuser
   ```

4. **Check database file permissions:**

   ```bash
   ls -la dmrserver/data/
   # Should be writable by Docker user
   ```

---

### Database Locked Error

**Symptom:**

```plain
django.db.utils.OperationalError: database is locked
```

**Causes & Solutions:**

1. **Multiple processes accessing database:** Restart container

   ```bash
   docker compose restart dmrserver
   ```

2. **SQLite limitation:** For production with multiple workers, consider PostgreSQL

3. **NFS/network storage issue:** SQLite doesn't work well on network file systems

---

### Cannot Create Superuser

**Symptom:**

```plain
Error: That username is already taken
```

**Solutions:**

1. **Check existing users:**

   ```bash
   docker exec dmrserver uv run python manage.py shell
   >>> from django.contrib.auth import get_user_model
   >>> User = get_user_model()
   >>> User.objects.all()
   >>> exit()
   ```

2. **Reset user password:**

   ```bash
   docker exec -it dmrserver uv run python manage.py changepassword username
   ```

3. **Create user programmatically:**

   ```bash
   docker exec dmrserver uv run python manage.py shell -c "
   from django.contrib.auth import get_user_model;
   User = get_user_model();
   User.objects.create_superuser('admin', 'admin@example.com', 'password123')
   "
   ```

## Network Issues

### Cannot Access Application

**Symptom:**

Browser shows "Can't reach this page" or times out.

**Solutions:**

1. **Verify containers are running:**

   ```bash
   docker compose ps
   # Both dmrserver and dmrnginx should be "Up"
   ```

2. **Check correct URL:**
   - Local: `http://localhost:8000`
   - Not: ~~<https://localhost:8000>~~ (note HTTP not HTTPS)

3. **Check firewall:**

   ```bash
   # macOS: System Preferences → Security & Privacy → Firewall
   # Linux: sudo ufw status
   ```

4. **Try different browser or incognito mode**

5. **Check port mapping:**

   ```bash
   docker compose ps
   # dmrnginx should show: 0.0.0.0:8000->8000/tcp
   ```

---

### 502 Bad Gateway

**Symptom:**

Nginx returns "502 Bad Gateway" error.

**Causes & Solutions:**

1. **Backend container not running:**

   ```bash
   docker compose ps
   docker logs dmrserver
   docker compose restart dmrserver
   ```

2. **Backend crashed:**

   ```bash
   docker logs dmrserver --tail 100
   # Look for Python errors
   ```

3. **Network issue between containers:**

   ```bash
   docker exec dmrnginx ping dmrserver
   docker compose restart
   ```

4. **Backend taking too long to start:**

   ```bash
   # Wait 30 seconds and try again
   sleep 30
   curl http://localhost:8000/api/
   ```

---

### 404 Not Found for Frontend

**Symptom:**

API works (`/api/` returns data) but frontend shows 404.

**Solutions:**

1. **Check frontend files exist:**

   ```bash
   ls -la react/dist/
   # Should contain index.html and assets/
   ```

2. **Check nginx volume mount:**

   ```bash
   docker inspect dmrnginx | grep -A 5 Mounts
   ```

3. **Check nginx logs:**

   ```bash
   docker logs dmrnginx
   tail -f log/nginx/error.log
   ```

4. **Restart nginx:**

   ```bash
   docker compose restart dmrnginx
   ```

---

### CORS Errors

**Symptom:**

Browser console shows CORS errors when accessing API.

**Solutions:**

1. **Check `dmrserver.env`:**

   ```env
   CORS_ALLOW_ALL_ORIGINS=True  # For development
   # or
   CORS_ALLOWED_ORIGINS=http://localhost:8000,http://localhost:5173
   ```

2. **Restart backend after changing environment:**

   ```bash
   docker compose restart dmrserver
   ```

3. **For production, use proper CORS configuration:**

   ```env
   CORS_ALLOW_ALL_ORIGINS=False
   CORS_ALLOWED_ORIGINS=https://yourdomain.com
   ```

## Frontend Issues

### Static Files Not Loading

**Symptom:**

Page displays but no CSS, images broken, console shows 404 errors.

**Solutions:**

1. **Collect static files:**

   ```bash
   docker exec dmrserver uv run python manage.py collectstatic --noinput
   ```

2. **Check static files directory:**

   ```bash
   ls -la dmrserver/data/static/
   # Should contain admin/, rest_framework/, etc.
   ```

3. **Check frontend files directory:**

   ```bash
   ls -la react/dist/
   # Should contain index.html and assets/
   ```

4. **Check nginx configuration:**

   ```bash
   docker exec dmrnginx nginx -t
   docker logs dmrnginx
   ```

5. **Restart nginx:**

   ```bash
   docker compose restart dmrnginx
   ```

---

### Frontend Shows Old Version

**Symptom:**

Deployed new frontend but still seeing old version.

**Solutions:**

1. **Clear browser cache:**
   - Hard refresh: Ctrl+Shift+R (Windows/Linux) or Cmd+Shift+R (macOS)
   - Or open incognito/private window

2. **Verify new files are in place:**

   ```bash
   ls -la react/dist/
   cat react/.version  # Check version
   ```

3. **Restart nginx:**

   ```bash
   docker compose restart dmrnginx
   ```

4. **Force rebuild:**

   ```bash
   ./deploy.sh build
   ```

---

### Frontend Environment Variables Not Working

**Symptom:**

Frontend can't connect to backend, shows wrong API URL.

**Solution:**

Frontend environment variables are embedded at build time. If you change them:

1. **Rebuild frontend:**

   ```bash
   cd react-ui
   # Edit .env file
   nano .env  # Change VITE_API_BASE_URL
   
   # Rebuild
   npm run build
   
   # Copy to deployment
   cp -r dist/* ../react/dist/
   ```

2. **Or download and configure pre-built release** (not recommended for API URL changes)

Note: For API URL changes, you must rebuild the frontend.

## Backend Issues

### Backend Import Errors

**Symptom:**

```plain
ModuleNotFoundError: No module named 'django'
ImportError: cannot import name '...'
```

**Solutions:**

1. **Rebuild container:**

   ```bash
   docker compose up -d --build dmrserver
   ```

2. **Check if uv.lock is in sync:**

   ```bash
   cd dmrserver
   git status
   # If uv.lock changed, rebuild container
   ```

3. **Clear Docker build cache:**

   ```bash
   docker compose build --no-cache dmrserver
   docker compose up -d dmrserver
   ```

---

### Backend Performance Issues

**Symptom:**

API requests are very slow.

**Solutions:**

1. **Check if DEBUG is enabled:**

   ```env
   DEBUG=False  # Should be False in production
   ```

2. **Check container resources:**

   ```bash
   docker stats
   ```

3. **Check database size:**

   ```bash
   du -h dmrserver/data/db.sqlite3
   ```

4. **Check logs for errors:**

   ```bash
   docker logs dmrserver | grep ERROR
   ```

---

### Secret Key Warning

**Symptom:**

```plain
WARNING: Insecure SECRET_KEY detected
```

**Solution:**

Generate and set a secure secret key:

```bash
# Generate new secret key
python3 -c "from django.core.management.utils import get_random_secret_key; print(get_random_secret_key())"

# Add to dmrserver.env
nano dmrserver.env
# SECRET_KEY=<generated-key-here>

# Restart backend
docker compose restart dmrserver
```

## Recovery Procedures

### Complete System Reset

If everything is broken and you want to start fresh:

```bash
# 1. Backup data (IMPORTANT!)
cp -r dmrserver/data ~/dmr-backup-$(date +%Y%m%d)

# 2. Stop and remove everything
docker compose down -v

# 3. Remove containers and images
docker rm -f dmrserver dmrnginx 2>/dev/null || true
docker rmi $(docker images -q 'dmr-*') 2>/dev/null || true

# 4. Clean rebuild
./deploy.sh rebuild --force

# 5. Restore data if needed
cp -r ~/dmr-backup-*/db.sqlite3 dmrserver/data/
docker exec dmrserver uv run python manage.py migrate
docker exec dmrserver uv run python manage.py collectstatic --noinput
```

---

## Getting More Help

### Collect Diagnostic Information

When reporting issues, include:

```bash
# System info
uname -a
docker --version
docker compose version

# Container status
docker compose ps

# Recent logs
docker logs dmrserver --tail 100 > backend-logs.txt
docker logs dmrnginx --tail 100 > nginx-logs.txt

# Deployment status
./deploy.sh status > status.txt
```

### Where to Get Help

1. **Check documentation:**
   - [Automated Deployment Guide](./AUTOMATED_DEPLOYMENT.md)
   - [Manual Deployment Guide](./MANUAL_DEPLOYMENT.md)
   - [Backend README](https://github.com/UWA-CITS5206-DMR/dmrserver)
   - [Frontend README](https://github.com/UWA-CITS5206-DMR/react-ui)

2. **GitHub Issues:**
   - [Deploy Repository Issues](https://github.com/UWA-CITS5206-DMR/deploy/issues)
   - [Backend Issues](https://github.com/UWA-CITS5206-DMR/dmrserver/issues)
   - [Frontend Issues](https://github.com/UWA-CITS5206-DMR/react-ui/issues)

3. **Include in issue report:**
   - Error messages (full output)
   - Steps to reproduce
   - System info (OS, Docker version)
   - Logs (backend and nginx)
   - What you've already tried

## Quick Reference

### Most Common Solutions

1. **Check environment file:** Ensure `dmrserver.env` exists and is configured
2. **Try rebuild:** `./deploy.sh rebuild`
3. **Check logs:** `docker logs dmrserver` and `docker logs dmrnginx`
4. **Restart services:** `docker compose restart`
5. **Clear browser cache:** Ctrl+Shift+R or incognito mode
6. **Check status:** `./deploy.sh status`

### Health Check Commands

```bash
# Quick health check
curl http://localhost:8000/api/
docker compose ps
./deploy.sh status

# Detailed check
docker logs dmrserver --tail 50
docker logs dmrnginx --tail 50
tail -f log/nginx/access.log
tail -f log/nginx/error.log
```
