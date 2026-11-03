#!/usr/bin/env bash
# ============================================================================
# ENTERPRISE E-COMMERCE DATABASE RESTORE UTILITY (Bash)
# Automates pg_restore for custom format dump files
# ============================================================================

set -euo pipefail

BACKUP_FILE="${1:-}"

if [[ -z "${BACKUP_FILE}" || ! -f "${BACKUP_FILE}" ]]; then
    echo "Usage: $0 <path_to_backup_dump_file>"
    exit 1
fi

HOST="${PGHOST:-localhost}"
PORT="${PGPORT:-5432}"
DATABASE="${PGDATABASE:-ecommerce_enterprise}"
USER="${PGUSER:-postgres}"

echo "=========================================================="
echo " Starting Database Restoration: ${DATABASE}"
echo " Source File: ${BACKUP_FILE}"
echo "=========================================================="

pg_restore -h "${HOST}" -p "${PORT}" -U "${USER}" -d "${DATABASE}" --clean --if-exists -v "${BACKUP_FILE}"

echo "=========================================================="
echo " [SUCCESS] Restore Completed Successfully!"
echo "=========================================================="
