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

# Arquivo de backup para restaurar
BACKUP_FILE="$1"

# --- Restauração ---

# Verifique se um arquivo de backup foi fornecido
if [ -z "$BACKUP_FILE" ]; then
  echo "Uso: $0 <arquivo_de_backup>"
  exit 1
fi

# Verifique se o arquivo de backup existe
if [ ! -f "$BACKUP_FILE" ]; then
  echo "Erro: Arquivo de backup não encontrado: $BACKUP_FILE"
  exit 1
fi

# Execute o psql
echo "Iniciando a restauração do banco de dados '$DB_NAME' a partir de '$BACKUP_FILE'..."
psql -h "$DB_HOST" -U "$DB_USER" -d "$DB_NAME" < "$BACKUP_FILE"

echo "Restauração bem-sucedida."
