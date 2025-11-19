# SCRIPT DE COPIA DE SEGURIDAD (BACKUP)

# Variables de destino
DESTINATION_USER="root" 
DESTINATION_HOST="backup_dest_server"
#DESTINATION_HOST="FAKE_FAILURE_HOST" #fallo forzado (solo para probar como se verian las grafica de prometheus)
DESTINATION_PATH="/var/backups/" # Directorio mapeado en el destino
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Directorios
SOURCE_DIR="/data/files_to_backup/"
LOG_FILE="/var/log/backup.log"
METRIC_DIR="/var/lib/node_exporter/textfile_collector"
METRIC_FILE="${METRIC_DIR}/backup_status.prom"

#directorios y archivos de prueba
mkdir -p $SOURCE_DIR
mkdir -p $METRIC_DIR
echo "Archivo de prueba" > ${SOURCE_DIR}/test_file_${TIMESTAMP}.txt
echo "==============================" >> $LOG_FILE
echo "Inicio de backup: $TIMESTAMP" >> $LOG_FILE

#Ejecutar RSYNC a través de SSH
# -a: modo archivo (preserva permisos, dueño, grupo, tiempo)
# -z: comprime los datos
# -e ssh: usa SSH como transporte
rsync -az -e ssh --log-file=$LOG_FILE $SOURCE_DIR ${DESTINATION_USER}@${DESTINATION_HOST}:${DESTINATION_PATH}
RSYNC_EXIT_CODE=$?

#Generar la Métrica para Prometheus (Textfile Collector)
if [ $RSYNC_EXIT_CODE -eq 0 ]; then
    STATUS_VALUE=1
    STATUS_MESSAGE="SUCCESS"
else
    STATUS_VALUE=0
    STATUS_MESSAGE="FAILURE"
fi

# Escribir la métrica en el archivo .prom
cat <<EOF > $METRIC_FILE
# HELP backup_last_status Estado del último trabajo de backup (1=Éxito, 0=Fallo).
# TYPE backup_last_status gauge
backup_last_status $STATUS_VALUE
# HELP backup_last_timestamp UNIX timestamp del último backup.
# TYPE backup_last_timestamp gauge
backup_last_timestamp $(date +%s)
# HELP backup_status_message Mensaje del último backup.
# TYPE backup_status_message gauge
backup_status_message{status="$STATUS_MESSAGE"} $STATUS_VALUE
EOF

echo "Estado: $STATUS_MESSAGE. Código de salida Rsync: $RSYNC_EXIT_CODE" >> $LOG_FILE
echo "Fin de backup." >> $LOG_FILE