#!/bin/bash

# Saia em caso de erro
set -e

# --- Configuração ---
# Substitua pelos seus dados do PostgreSQL do Render
DB_USER="seu_usuario_do_banco_de_dados"
DB_HOST="seu_host_do_banco_de_dados"
DB_NAME="seu_nome_do_banco_de_dados"

# É recomendado usar um arquivo .pgpass para a senha
# ou definir a variável de ambiente PGPASSWORD.
# export PGPASSWORD="sua_senha_do_banco_de_dados"

# Diretório para armazenar os backups
BACKUP_DIR="./render_backups"

# Número de dias para manter os backups
RETENTION_DAYS=7

# --- Backup ---

# Crie o diretório de backup se ele não existir
mkdir -p "$BACKUP_DIR"

# Crie um nome de arquivo de backup com data e hora
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="$BACKUP_DIR/backup-$TIMESTAMP.sql"

# Execute o pg_dump
echo "Iniciando o backup do banco de dados '$DB_NAME'..."
pg_dump -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" -F p > "$BACKUP_FILE"

echo "Backup bem-sucedido: $BACKUP_FILE"

# --- Limpeza de backups antigos ---
echo "Limpando backups antigos..."
find "$BACKUP_DIR" -type f -name "*.sql" -mtime +$RETENTION_DAYS -delete

echo "Limpeza completa."
