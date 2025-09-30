# Database Setup Script for Laravel
# This script configures MariaDB and creates the necessary database and user

param(
    [string]$RootPassword = "root123",
    [string]$DatabaseName = "laravel_starter",
    [string]$DatabaseUser = "laravel_user",
    [string]$DatabasePassword = "laravel_pass"
)

# Ensure script runs with administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "This script requires Administrator privileges. Please run as Administrator." -ForegroundColor Red
    pause
    exit 1
}

Write-Host "=== Database Setup Script ===" -ForegroundColor Green
Write-Host "Configuring MariaDB for Laravel application..." -ForegroundColor Yellow

$BaseDir = "C:\webserver"
$MariaDBDir = "$BaseDir\mariadb"

# Check if MariaDB service is running
$service = Get-Service -Name "MariaDB" -ErrorAction SilentlyContinue
if ($service -eq $null) {
    Write-Host "MariaDB service not found. Please run setup-windows-server.ps1 first." -ForegroundColor Red
    exit 1
}

if ($service.Status -ne "Running") {
    Write-Host "Starting MariaDB service..." -ForegroundColor Yellow
    Start-Service -Name "MariaDB"
    Start-Sleep -Seconds 5
}

# Wait for MariaDB to be ready
Write-Host "Waiting for MariaDB to be ready..." -ForegroundColor Yellow
$maxAttempts = 30
$attempt = 0
do {
    $attempt++
    Write-Host "Checking MariaDB connection (attempt $attempt/$maxAttempts)..." -ForegroundColor Yellow
    Start-Sleep -Seconds 2
    $mysqlTest = & "$MariaDBDir\bin\mysql.exe" -u root -p$RootPassword -e "SELECT 1;" 2>$null
} while ($LASTEXITCODE -ne 0 -and $attempt -lt $maxAttempts)

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to connect to MariaDB. Please check the service and root password." -ForegroundColor Red
    exit 1
}

Write-Host "MariaDB is ready!" -ForegroundColor Green

# Create database and user
Write-Host "Creating database '$DatabaseName' and user '$DatabaseUser'..." -ForegroundColor Yellow

$sqlCommands = @"
-- Create database
DROP DATABASE IF EXISTS $DatabaseName;
CREATE DATABASE $DatabaseName CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Create user
DROP USER IF EXISTS '$DatabaseUser'@'localhost';
CREATE USER '$DatabaseUser'@'localhost' IDENTIFIED BY '$DatabasePassword';

-- Grant privileges
GRANT ALL PRIVILEGES ON $DatabaseName.* TO '$DatabaseUser'@'localhost';
FLUSH PRIVILEGES;

-- Show databases and users
SHOW DATABASES;
SELECT User, Host FROM mysql.user WHERE User = '$DatabaseUser';
"@

$tempSqlFile = "$env:TEMP\setup_database.sql"
$sqlCommands | Out-File -FilePath $tempSqlFile -Encoding UTF8

# Execute SQL commands
& "$MariaDBDir\bin\mysql.exe" -u root -p$RootPassword < $tempSqlFile

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to create database and user" -ForegroundColor Red
    Remove-Item $tempSqlFile -ErrorAction SilentlyContinue
    exit 1
}

# Clean up
Remove-Item $tempSqlFile -ErrorAction SilentlyContinue

# Test the new user connection
Write-Host "Testing database connection with new user..." -ForegroundColor Yellow
$testQuery = "SELECT DATABASE(), USER(), NOW();"
$testResult = $testQuery | & "$MariaDBDir\bin\mysql.exe" -u $DatabaseUser -p$DatabasePassword $DatabaseName

if ($LASTEXITCODE -eq 0) {
    Write-Host "Database connection test successful!" -ForegroundColor Green
} else {
    Write-Host "Database connection test failed!" -ForegroundColor Red
    exit 1
}

# Create database backup script
$backupScript = @"
@echo off
echo Creating database backup...
set BACKUP_DIR=$BaseDir\backups
set BACKUP_FILE=%BACKUP_DIR%\laravel_starter_backup_%date:~-4,4%%date:~-10,2%%date:~-7,2%_%time:~0,2%%time:~3,2%%time:~6,2%.sql

if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%"

"$MariaDBDir\bin\mysqldump.exe" -u $DatabaseUser -p$DatabasePassword $DatabaseName > "%BACKUP_FILE%"

if %ERRORLEVEL% EQU 0 (
    echo Backup created successfully: %BACKUP_FILE%
) else (
    echo Backup failed!
)

pause
"@

$backupScript | Out-File -FilePath "$BaseDir\backup-database.bat" -Encoding ASCII

# Create database restore script template
$restoreScript = @"
@echo off
echo Database Restore Script
echo.
echo WARNING: This will replace all existing data in the database!
echo.
set /p BACKUP_FILE="Enter backup file path: "
set /p CONFIRM="Are you sure? (yes/no): "

if /I "%CONFIRM%" NEQ "yes" (
    echo Restore cancelled.
    pause
    exit /b
)

echo Restoring database from %BACKUP_FILE%...
"$MariaDBDir\bin\mysql.exe" -u $DatabaseUser -p$DatabasePassword $DatabaseName < "%BACKUP_FILE%"

if %ERRORLEVEL% EQU 0 (
    echo Database restored successfully!
) else (
    echo Database restore failed!
)

pause
"@

$restoreScript | Out-File -FilePath "$BaseDir\restore-database.bat" -Encoding ASCII

Write-Host "=== Database Setup Complete ===" -ForegroundColor Green
Write-Host "Database configuration:" -ForegroundColor Yellow
Write-Host "- Database: $DatabaseName" -ForegroundColor White
Write-Host "- User: $DatabaseUser" -ForegroundColor White
Write-Host "- Password: $DatabasePassword" -ForegroundColor White
Write-Host "- Host: localhost" -ForegroundColor White
Write-Host "- Port: 3306" -ForegroundColor White

Write-Host ""
Write-Host "Additional tools created:" -ForegroundColor Yellow
Write-Host "- Backup script: $BaseDir\backup-database.bat" -ForegroundColor White
Write-Host "- Restore script: $BaseDir\restore-database.bat" -ForegroundColor White

Write-Host ""
Write-Host "Database is ready for Laravel application!" -ForegroundColor Green

pause