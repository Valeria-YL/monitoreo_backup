# imagen ligera de Linux
FROM ubuntu:20.04


ENV NODE_EXPORTER_VERSION="1.8.0"
ENV NODE_EXPORTER_FILE="node_exporter-${NODE_EXPORTER_VERSION}.linux-amd64"
ENV NODE_EXPORTER_URL="https://github.com/prometheus/node_exporter/releases/download/v${NODE_EXPORTER_VERSION}/${NODE_EXPORTER_FILE}.tar.gz"

# Instala software esencial (sin node-exporter)
RUN apt-get update && \
    apt-get install -y openssh-server rsync cron supervisor net-tools procps curl wget tar && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Descarga e instala Node Exporter
RUN wget ${NODE_EXPORTER_URL} -O /tmp/node_exporter.tar.gz && \
    tar -zxvf /tmp/node_exporter.tar.gz -C /tmp/ && \
    mv /tmp/${NODE_EXPORTER_FILE}/node_exporter /usr/local/bin/ && \
    rm -rf /tmp/node_exporter.tar.gz /tmp/${NODE_EXPORTER_FILE}

# Configuración básica de SSH
RUN mkdir -p /run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin yes/' /etc/ssh/sshd_config && \
    echo 'root:rootpass' | chpasswd # Establece una contraseña para root (solo para testing interno)

# Crea la carpeta para el Textfile Collector
RUN mkdir -p /var/lib/node_exporter/textfile_collector

# Define el puerto del Node Exporter
EXPOSE 9100

# Configuración de Supervisor para correr múltiples servicios (SSH y Node Exporter)
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Comando por defecto (será reemplazado por la directiva entrypoint en docker-compose)
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]