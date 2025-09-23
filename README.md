# DMR Deployment

## Prerequisites

- Docker and Docker Compose installed on macOS/Linux.
- Access to the repository files and permission to run the `deploy.sh` script.

## Quick start

1. Review environment variables in `dmrserver.env` and update any values as needed.
2. Make the deploy script executable (if not already):

    ```bash
    chmod +x deploy.sh
    ```

3. Run the deploy script (it will use `compose.yaml` to bring up services):

    ```bash
    ./deploy.sh
    ```

4. Verify services with Docker Compose:

    ```bash
    docker compose ps
    ```

5. Check nginx configuration in the `nginx/` directory. The main nginx config is `nginx/nginx.conf` and site configs are under `nginx/conf.d/` and `nginx/default.d/`.

## Files of note

- `compose.yaml` — Docker Compose configuration used by `deploy.sh`.
- `deploy.sh` — Simple script to orchestrate deployment steps.
- `dmrserver.env` — Environment variables for Django server.
- `nginx/` — nginx configurations.
