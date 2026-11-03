# ============================================================================
# ENTERPRISE E-COMMERCE DATABASE RESTORE UTILITY (PowerShell)
# Automates pg_restore for custom format dump files
# ============================================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$BackupFile,
    [string]$HostName = "localhost",
    [string]$Port = "5432",
    [string]$Database = "ecommerce_enterprise",
    [string]$User = "postgres",
    [switch]$Clean = $true
)

if (!(Test-Path -Path $BackupFile)) {
    Write-Host "[ERROR] Target backup file does not exist: $BackupFile" -ForegroundColor Red
    exit 1
}

Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host " Starting PostgreSQL Database Restore: $Database" -ForegroundColor Cyan
Write-Host " Source Dump: $BackupFile" -ForegroundColor Cyan
Write-Host "==========================================================" -ForegroundColor Cyan

$cleanFlag = if ($Clean) { "--clean --if-exists" } else { "" }

$restoreCmd = "pg_restore -h $HostName -p $Port -U $User -d $Database $cleanFlag -v `"$BackupFile`""
Write-Host "Executing pg_restore..." -ForegroundColor Yellow
Invoke-Expression $restoreCmd

Write-Host "[SUCCESS] Database restoration complete." -ForegroundColor Green
