WORK_DIR=$(
    cd $(dirname $0)
    pwd
)

cd $WORK_DIR

if [ ! -f "$WORK_DIR/nginx/dhparam.pem" ]; then
    echo "Generating DH parameters. This may take a while..."
    openssl dhparam -out $WORK_DIR/nginx/dhparam.pem 4096
    echo "DH parameters generated and saved to $WORK_DIR/nginx/dhparam.pem"
else
    echo "DH parameters already exist. Skipping generation."
    exit 0
fi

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
