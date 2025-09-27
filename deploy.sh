WORK_DIR=$(
    cd $(dirname $0)
    pwd
)

cd $WORK_DIR

if [ ! -d "$WORK_DIR/dmrserver" ]; then
    echo "Cloning dmrserver repository..."
    git clone https://github.com/UWA-CITS5206-DMR/dmrserver
else
    echo "dmrserver directory already exists. Skipping clone."
    exit 0
fi

docker compose up -d --build
sleep 5
docker exec -it dmrserver uv run python manage.py migrate
docker exec -it dmrserver uv run python manage.py collectstatic
