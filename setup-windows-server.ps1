# Windows Server Setup Script for Laravel Deployment
# This script installs PHP 8.1, Nginx, MariaDB, Composer, Node.js, and other requirements

# Ensure script runs with administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "This script requires Administrator privileges. Please run as Administrator." -ForegroundColor Red
    pause
    exit 1
}

Write-Host "=== Laravel Server Setup Script ===" -ForegroundColor Green
Write-Host "Setting up development environment on Windows..." -ForegroundColor Yellow

# Set timezone to Asia/Jakarta
Write-Host "Setting timezone to Asia/Jakarta..." -ForegroundColor Yellow
Set-TimeZone -Id "SE Asia Standard Time"

# Create directories
$BaseDir = "C:\webserver"
$PHPDir = "$BaseDir\php"
$NginxDir = "$BaseDir\nginx"
$MariaDBDir = "$BaseDir\mariadb"
$TempDir = "$BaseDir\temp"

New-Item -ItemType Directory -Force -Path $BaseDir, $PHPDir, $NginxDir, $MariaDBDir, $TempDir

# Function to download files
function Download-File {
    param(
        [string]$Url,
        [string]$Output
    )
    try {
        Write-Host "Downloading $Url..." -ForegroundColor Yellow
        Invoke-WebRequest -Uri $Url -OutFile $Output -UseBasicParsing
        Write-Host "Downloaded successfully: $Output" -ForegroundColor Green
    }
    catch {
        Write-Host "Failed to download $Url" -ForegroundColor Red
        Write-Host $_.Exception.Message -ForegroundColor Red
        exit 1
    }
}

# Install Chocolatey
Write-Host "Installing Chocolatey..." -ForegroundColor Yellow
Set-ExecutionPolicy Bypass -Scope Process -Force
[System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Install basic tools via Chocolatey
Write-Host "Installing basic tools..." -ForegroundColor Yellow
choco install -y git curl 7zip python3 pip3

# Install Node.js 16.x
Write-Host "Installing Node.js 16.x..." -ForegroundColor Yellow
choco install -y nodejs --version=16.20.2

# Install Docker Desktop
Write-Host "Installing Docker Desktop..." -ForegroundColor Yellow
choco install -y docker-desktop

# Download and install Visual C++ Redistributable (required for PHP)
Write-Host "Installing Visual C++ Redistributable..." -ForegroundColor Yellow
$vcRedistUrl = "https://aka.ms/vs/17/release/vc_redist.x64.exe"
Download-File -Url $vcRedistUrl -Output "$TempDir\vc_redist.x64.exe"
Start-Process -FilePath "$TempDir\vc_redist.x64.exe" -ArgumentList "/quiet" -Wait

# Download and install PHP 8.1
Write-Host "Installing PHP 8.1..." -ForegroundColor Yellow
$phpUrl = "https://windows.php.net/downloads/releases/php-8.1.29-Win32-vs16-x64.zip"
Download-File -Url $phpUrl -Output "$TempDir\php-8.1.29.zip"

# Extract PHP
Expand-Archive -Path "$TempDir\php-8.1.29.zip" -DestinationPath $PHPDir -Force

# Configure PHP
Copy-Item "$PHPDir\php.ini-production" "$PHPDir\php.ini"

# Enable required PHP extensions
$phpIni = Get-Content "$PHPDir\php.ini"
$phpIni = $phpIni -replace ';extension=curl', 'extension=curl'
$phpIni = $phpIni -replace ';extension=fileinfo', 'extension=fileinfo'
$phpIni = $phpIni -replace ';extension=gd', 'extension=gd'
$phpIni = $phpIni -replace ';extension=mbstring', 'extension=mbstring'
$phpIni = $phpIni -replace ';extension=openssl', 'extension=openssl'
$phpIni = $phpIni -replace ';extension=pdo_mysql', 'extension=pdo_mysql'
$phpIni = $phpIni -replace ';extension=zip', 'extension=zip'
$phpIni = $phpIni -replace ';extension=mysqli', 'extension=mysqli'
$phpIni | Set-Content "$PHPDir\php.ini"

# Add PHP to PATH
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
if ($currentPath -notlike "*$PHPDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$PHPDir", "Machine")
}

# Download and install Composer
Write-Host "Installing Composer..." -ForegroundColor Yellow
$composerUrl = "https://getcomposer.org/installer"
Download-File -Url $composerUrl -Output "$TempDir\composer-setup.php"
& "$PHPDir\php.exe" "$TempDir\composer-setup.php" --install-dir="$PHPDir" --filename=composer.phar

# Create composer.bat for global access
@"
@echo off
php "$PHPDir\composer.phar" %*
"@ | Out-File -FilePath "$PHPDir\composer.bat" -Encoding ASCII

# Download and install Nginx
Write-Host "Installing Nginx..." -ForegroundColor Yellow
$nginxUrl = "http://nginx.org/download/nginx-1.21.6.zip"
Download-File -Url $nginxUrl -Output "$TempDir\nginx-1.21.6.zip"
Expand-Archive -Path "$TempDir\nginx-1.21.6.zip" -DestinationPath "$TempDir" -Force
Move-Item "$TempDir\nginx-1.21.6\*" $NginxDir -Force

# Download and install MariaDB
Write-Host "Installing MariaDB..." -ForegroundColor Yellow
$mariaDBUrl = "https://archive.mariadb.org/mariadb-10.11.6/winx64-packages/mariadb-10.11.6-winx64.zip"
Download-File -Url $mariaDBUrl -Output "$TempDir\mariadb-10.11.6.zip"
Expand-Archive -Path "$TempDir\mariadb-10.11.6.zip" -DestinationPath "$TempDir" -Force
Move-Item "$TempDir\mariadb-10.11.6-winx64\*" $MariaDBDir -Force

# Initialize MariaDB
Write-Host "Initializing MariaDB..." -ForegroundColor Yellow
& "$MariaDBDir\bin\mysql_install_db.exe" --datadir="$MariaDBDir\data" --service="MariaDB" --password="root123"

# Create MariaDB service
Write-Host "Creating MariaDB service..." -ForegroundColor Yellow
& "$MariaDBDir\bin\mysqld.exe" --install MariaDB --defaults-file="$MariaDBDir\my.ini"

# Start MariaDB service
Start-Service -Name "MariaDB"

# Create MariaDB configuration
@"
[mysqld]
port=3306
datadir=$($MariaDBDir.Replace('\','/'))/data
default-storage-engine=innodb
sql-mode="STRICT_TRANS_TABLES,ERROR_FOR_DIVISION_BY_ZERO,NO_AUTO_CREATE_USER,NO_ENGINE_SUBSTITUTION"
max_connections=100

[mysql]
default-character-set=utf8mb4

[client]
port=3306
default-character-set=utf8mb4
"@ | Out-File -FilePath "$MariaDBDir\my.ini" -Encoding UTF8

# Add MariaDB to PATH
$currentPath = [Environment]::GetEnvironmentVariable("Path", "Machine")
if ($currentPath -notlike "*$MariaDBDir\bin*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$MariaDBDir\bin", "Machine")
}

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

Write-Host "=== Installation Complete ===" -ForegroundColor Green
Write-Host "Installed components:" -ForegroundColor Yellow
Write-Host "- PHP 8.1 at: $PHPDir" -ForegroundColor White
Write-Host "- Nginx at: $NginxDir" -ForegroundColor White
Write-Host "- MariaDB at: $MariaDBDir" -ForegroundColor White
Write-Host "- Composer available globally" -ForegroundColor White
Write-Host "- Node.js and NPM installed via Chocolatey" -ForegroundColor White
Write-Host "- Git, curl, 7zip, Python3 installed" -ForegroundColor White
Write-Host "- Docker Desktop installed" -ForegroundColor White

Write-Host ""
Write-Host "Next steps:" -ForegroundColor Green
Write-Host "1. Restart your command prompt to refresh PATH variables" -ForegroundColor Yellow
Write-Host "2. Run the deploy-laravel.ps1 script to deploy the Laravel application" -ForegroundColor Yellow
Write-Host "3. Configure Nginx with the provided configuration files" -ForegroundColor Yellow

Write-Host ""
Write-Host "MariaDB root password: root123" -ForegroundColor Red
Write-Host "Make sure to change this password in production!" -ForegroundColor Red

pause