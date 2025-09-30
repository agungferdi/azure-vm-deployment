# Laravel Deployment Script
# This script clones the Laravel starter project and sets it up for deployment

param(
    [string]$ProjectPath = "C:\webserver\laravel-app",
    [string]$Domain = "localhost",
    [string]$DBPassword = "root123"
)

# Ensure script runs with administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "This script requires Administrator privileges. Please run as Administrator." -ForegroundColor Red
    pause
    exit 1
}

Write-Host "=== Laravel Application Deployment ===" -ForegroundColor Green
Write-Host "Deploying Laravel Starter application..." -ForegroundColor Yellow

# Set paths
$BaseDir = "C:\webserver"
$PHPDir = "$BaseDir\php"
$NginxDir = "$BaseDir\nginx"
$MariaDBDir = "$BaseDir\mariadb"

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Clone the Laravel starter repository
Write-Host "Cloning Laravel Starter repository..." -ForegroundColor Yellow
if (Test-Path $ProjectPath) {
    Write-Host "Project directory already exists. Removing..." -ForegroundColor Yellow
    Remove-Item -Path $ProjectPath -Recurse -Force
}

git clone https://github.com/nasirkhan/laravel-starter.git $ProjectPath

if (-not (Test-Path $ProjectPath)) {
    Write-Host "Failed to clone repository" -ForegroundColor Red
    exit 1
}

Set-Location $ProjectPath

# Install Composer dependencies
Write-Host "Installing Composer dependencies..." -ForegroundColor Yellow
& "$PHPDir\php.exe" "$PHPDir\composer.phar" install --no-dev --optimize-autoloader

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to install Composer dependencies" -ForegroundColor Red
    exit 1
}

# Install NPM dependencies
Write-Host "Installing NPM dependencies..." -ForegroundColor Yellow
npm install

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to install NPM dependencies" -ForegroundColor Red
    exit 1
}

# Build frontend assets
Write-Host "Building frontend assets..." -ForegroundColor Yellow
npm run build

# Copy .env file
Write-Host "Setting up environment configuration..." -ForegroundColor Yellow
Copy-Item ".env.example" ".env"

# Configure .env file
$envContent = Get-Content ".env"
$envContent = $envContent -replace "APP_NAME=.*", "APP_NAME=""Laravel Starter"""
$envContent = $envContent -replace "APP_ENV=.*", "APP_ENV=production"
$envContent = $envContent -replace "APP_DEBUG=.*", "APP_DEBUG=false"
$envContent = $envContent -replace "APP_URL=.*", "APP_URL=http://$Domain"

# Database configuration
$envContent = $envContent -replace "DB_CONNECTION=.*", "DB_CONNECTION=mysql"
$envContent = $envContent -replace "DB_HOST=.*", "DB_HOST=127.0.0.1"
$envContent = $envContent -replace "DB_PORT=.*", "DB_PORT=3306"
$envContent = $envContent -replace "DB_DATABASE=.*", "DB_DATABASE=laravel_starter"
$envContent = $envContent -replace "DB_USERNAME=.*", "DB_USERNAME=laravel_user"
$envContent = $envContent -replace "DB_PASSWORD=.*", "DB_PASSWORD=laravel_pass"

# Mail configuration for SendinBlue (Brevo)
$envContent += @"

# Mail Configuration (SendinBlue/Brevo)
MAIL_MAILER=smtp
MAIL_HOST=smtp-relay.sendinblue.com
MAIL_PORT=587
MAIL_USERNAME=your_sendinblue_email@example.com
MAIL_PASSWORD=your_sendinblue_smtp_key
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS=your_sendinblue_email@example.com
MAIL_FROM_NAME="${'${'}APP_NAME${'}'}"
"@

$envContent | Set-Content ".env"

# Generate application key
Write-Host "Generating application key..." -ForegroundColor Yellow
& "$PHPDir\php.exe" artisan key:generate --force

# Set up database
Write-Host "Setting up database..." -ForegroundColor Yellow

# Wait for MariaDB to be ready
$maxAttempts = 30
$attempt = 0
do {
    $attempt++
    Write-Host "Waiting for MariaDB to be ready (attempt $attempt/$maxAttempts)..." -ForegroundColor Yellow
    Start-Sleep -Seconds 2
    $mysqlTest = & "$MariaDBDir\bin\mysql.exe" -u root -p$DBPassword -e "SELECT 1;" 2>$null
} while ($LASTEXITCODE -ne 0 -and $attempt -lt $maxAttempts)

if ($LASTEXITCODE -ne 0) {
    Write-Host "MariaDB is not ready. Please check the MariaDB service." -ForegroundColor Red
    exit 1
}

# Create database and user
Write-Host "Creating database and user..." -ForegroundColor Yellow
$sqlCommands = @"
CREATE DATABASE IF NOT EXISTS laravel_starter CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS 'laravel_user'@'localhost' IDENTIFIED BY 'laravel_pass';
GRANT ALL PRIVILEGES ON laravel_starter.* TO 'laravel_user'@'localhost';
FLUSH PRIVILEGES;
"@

$sqlCommands | & "$MariaDBDir\bin\mysql.exe" -u root -p$DBPassword

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to create database and user" -ForegroundColor Red
    exit 1
}

# Run database migrations
Write-Host "Running database migrations..." -ForegroundColor Yellow
& "$PHPDir\php.exe" artisan migrate --force

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to run migrations" -ForegroundColor Red
    exit 1
}

# Seed the database
Write-Host "Seeding database..." -ForegroundColor Yellow
& "$PHPDir\php.exe" artisan db:seed --force

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to seed database" -ForegroundColor Red
    exit 1
}

# Set up storage link
Write-Host "Creating storage link..." -ForegroundColor Yellow
& "$PHPDir\php.exe" artisan storage:link

# Set permissions for storage and cache directories
Write-Host "Setting up directory permissions..." -ForegroundColor Yellow
$directories = @("storage", "bootstrap\cache")
foreach ($dir in $directories) {
    if (Test-Path $dir) {
        # Grant full control to IIS_IUSRS and Users
        icacls $dir /grant "IIS_IUSRS:(OI)(CI)F" /T
        icacls $dir /grant "Users:(OI)(CI)F" /T
    }
}

# Clear and cache configuration
Write-Host "Optimizing application..." -ForegroundColor Yellow
& "$PHPDir\php.exe" artisan config:clear
& "$PHPDir\php.exe" artisan cache:clear
& "$PHPDir\php.exe" artisan route:clear
& "$PHPDir\php.exe" artisan view:clear

& "$PHPDir\php.exe" artisan config:cache
& "$PHPDir\php.exe" artisan route:cache
& "$PHPDir\php.exe" artisan view:cache

Write-Host "=== Laravel Application Deployed Successfully ===" -ForegroundColor Green
Write-Host "Application path: $ProjectPath" -ForegroundColor Yellow
Write-Host "Database: laravel_starter" -ForegroundColor Yellow
Write-Host "Database user: laravel_user" -ForegroundColor Yellow
Write-Host "Database password: laravel_pass" -ForegroundColor Yellow
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Green
Write-Host "1. Configure Nginx to serve the application" -ForegroundColor Yellow
Write-Host "2. Update .env file with your SendinBlue SMTP credentials" -ForegroundColor Yellow
Write-Host "3. Start Nginx service" -ForegroundColor Yellow
Write-Host "4. Access your application at: http://$Domain" -ForegroundColor Yellow

Write-Host ""
Write-Host "Default admin credentials:" -ForegroundColor Red
Write-Host "Email: super@admin.com" -ForegroundColor Red
Write-Host "Password: secret" -ForegroundColor Red

pause