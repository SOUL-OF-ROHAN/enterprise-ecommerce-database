# ============================================================================
# ENTERPRISE E-COMMERCE DATABASE BACKUP UTILITY (PowerShell)
# Automates pg_dump backups (Full Schema + Data, Custom Compressed Format)
# ============================================================================

param(
    [string]$HostName = "localhost",
    [string]$Port = "5432",
    [string]$Database = "ecommerce_enterprise",
    [string]$User = "postgres",
    [string]$BackupDir = "./backups"
)

$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupFile = "$BackupDir/${Database}_backup_$Timestamp.dump"
$SqlFile = "$BackupDir/${Database}_schema_data_$Timestamp.sql"

if (!(Test-Path -Path $BackupDir)) {
    New-Item -ItemType Directory -Path $BackupDir | Out-Null
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting PostgreSQL Database Backup: $Database" -ForegroundColor Cyan
Write-Host " Host: $HostName:$Port | User: $User" -ForegroundColor Cyan
Write-Host " Output File: $BackupFile" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

# 1. Custom Format Compressed Backup (Suitable for pg_restore)
Write-Host "Creating custom compressed backup..." -ForegroundColor Yellow
$pgDumpCmd = "pg_dump -h $HostName -p $Port -U $User -F c -b -v -f `"$BackupFile`" $Database"
Invoke-Expression $pgDumpCmd

# 2. Plain-text SQL Backup (Human readable / portable)
Write-Host "Creating plain-text SQL archive..." -ForegroundColor Yellow
$sqlDumpCmd = "pg_dump -h $HostName -p $Port -U $User -F p -f `"$SqlFile`" $Database"
Invoke-Expression $sqlDumpCmd

if (Test-Path $BackupFile) {
    $size = (Get-Item $BackupFile).Length / 1MB
    Write-Host "[SUCCESS] Backup completed successfully! ($([math]::Round($size, 2)) MB)" -ForegroundColor Green
} else {
    Write-Host "[ERROR] Backup process encountered issues." -ForegroundColor Red
}
