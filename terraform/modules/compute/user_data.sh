#!/bin/bash
# TODO: Ajuste a versão do Docker ou o repositório de origem se necessário.
set -euo pipefail

# ---------------------------------------------------------------------------
# Instala o Docker Engine e Docker Compose v2 (Amazon Linux 2023)
# ---------------------------------------------------------------------------
dnf update -y
dnf install -y docker
systemctl enable --now docker
usermod -aG docker ec2-user

# Instala o plugin Docker Compose v2
mkdir -p /usr/local/lib/docker/cli-plugins
curl -SL "https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64" \
  -o /usr/local/lib/docker/cli-plugins/docker-compose
chmod +x /usr/local/lib/docker/cli-plugins/docker-compose

# ---------------------------------------------------------------------------
# Prepara o diretório da aplicação
# ---------------------------------------------------------------------------
mkdir -p /opt/moodle/docker

# Cria o docker-compose.yml para o Moodle apontando para o RDS externo
cat > /opt/moodle/docker/docker-compose.yml << 'COMPOSE'
services:
  moodle:
    image: bitnami/moodle:4.1
    restart: unless-stopped
    ports:
      - "80:8080"
    env_file:
      - .env
    volumes:
      - moodle_data:/bitnami/moodle
      - moodle_www:/bitnami/moodledata

volumes:
  moodle_data:
  moodle_www:
COMPOSE

# ---------------------------------------------------------------------------
# Cria o .env com as variáveis de conexão ao RDS
# ---------------------------------------------------------------------------
cat > /opt/moodle/docker/.env << ENVFILE
MOODLE_DATABASE_TYPE=pgsql
MOODLE_DATABASE_HOST=${db_host}
MOODLE_DATABASE_PORT_NUMBER=${db_port}
MOODLE_DATABASE_NAME=${db_name}
MOODLE_DATABASE_USER=${db_username}
MOODLE_DATABASE_PASSWORD=${db_password}
MOODLE_USERNAME=admin
MOODLE_PASSWORD=Admin1234!
MOODLE_SITE_NAME=Moodle Challenge
ENVFILE

# ---------------------------------------------------------------------------
# Sobe o Moodle
# ---------------------------------------------------------------------------
cd /opt/moodle/docker
docker compose up -d

echo "Moodle iniciado com sucesso." >> /var/log/user-data.log
