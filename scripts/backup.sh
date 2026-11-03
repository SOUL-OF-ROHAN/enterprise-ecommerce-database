#!/usr/bin/env bash
# ============================================================================
# ENTERPRISE E-COMMERCE DATABASE BACKUP UTILITY (Bash)
# Automates pg_dump backups (Full Schema + Data, Custom Compressed Format)
# ============================================================================

set -euo pipefail

HOST="${PGHOST:-localhost}"
PORT="${PGPORT:-5432}"
DATABASE="${PGDATABASE:-ecommerce_enterprise}"
USER="${PGUSER:-postgres}"
BACKUP_DIR="${BACKUP_DIR:-./backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

mkdir -p "${BACKUP_DIR}"

BACKUP_FILE="${BACKUP_DIR}/${DATABASE}_backup_${TIMESTAMP}.dump"
SQL_FILE="${BACKUP_DIR}/${DATABASE}_schema_data_${TIMESTAMP}.sql"

echo "=========================================================="
echo " Starting PostgreSQL Database Backup: ${DATABASE}"
echo " Host: ${HOST}:${PORT} | User: ${USER}"
echo " Target: ${BACKUP_FILE}"
echo "=========================================================="

# 1. Compressed custom archive
pg_dump -h "${HOST}" -p "${PORT}" -U "${USER}" -F c -b -v -f "${BACKUP_FILE}" "${DATABASE}"

# 2. Plain text SQL
pg_dump -h "${HOST}" -p "${PORT}" -U "${USER}" -F p -f "${SQL_FILE}" "${DATABASE}"

echo "=========================================================="
echo " [SUCCESS] Database Backup Completed Successfully!"
ls -lh "${BACKUP_FILE}"
echo "=========================================================="
