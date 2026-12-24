#!/bin/bash

set -euo pipefail

SFTP_HOST="192.168.10.8"
SFTP_PORT="22"
SFTP_USER="MonElePDP"
SFTP_KEY="/home/id_analitica_demo.key"

LOCAL_DIR="/root/reportes_compartamos"

S3_BUCKET="s3://prd-datalake-silver-zone-temp-637423440311/compartamos_sftp/transaction/"

LOG_FILE="/var/log/sync_compartamos.log"

exec > >(tee -a "$LOG_FILE") 2>&1

echo "=========================================="
echo "Inicio: $(date)"
echo "=========================================="

command -v sftp >/dev/null || {
    echo "ERROR: sftp no est├í instalado"
    exit 1
}

command -v aws >/dev/null || {
    echo "ERROR: AWS CLI no est├í instalado"
    exit 1
}

[ -f "$SFTP_KEY" ] || {
    echo "ERROR: No existe la llave $SFTP_KEY"
    exit 1
}

mkdir -p "$LOCAL_DIR"
chmod 600 "$SFTP_KEY"


echo "Conectando al SFTP..."

sftp -i "$SFTP_KEY" \
     -P "$SFTP_PORT" \
     -o BatchMode=yes \
     "$SFTP_USER@$SFTP_HOST" <<EOF
cd OutFiat
lcd $LOCAL_DIR
mget *.csv
bye
EOF

echo "Descarga finalizada."


if ! compgen -G "$LOCAL_DIR/*.csv" > /dev/null; then
    echo "No se encontraron CSV."
    exit 0
fi


echo "Subiendo CSV a S3..."

aws s3 cp "$LOCAL_DIR/" "$S3_BUCKET" \
    --recursive \
    --exclude "*" \
    --include "*.csv"

echo "Carga a S3 finalizada."

echo "=========================================="
echo "Proceso completado: $(date)"
echo "=========================================="
