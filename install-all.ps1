# Master Installation Script - Laravel on Windows VM
# This script runs all installation and configuration steps automatically

param(
    [string]$Domain = "localhost",
    [string]$AppName = "Laravel Starter",
    [switch]$SkipServerSetup,
    [switch]$QuickSetup
)

# Ensure script runs with administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "============================================" -ForegroundColor Red
    Write-Host "ERROR: Administrator privileges required!" -ForegroundColor Red
    Write-Host "============================================" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please run PowerShell as Administrator and try again." -ForegroundColor Yellow
    Write-Host "Right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    pause
    exit 1
}

Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                  LARAVEL DEPLOYMENT AUTOMATION              ║" -ForegroundColor Cyan
Write-Host "║                     Windows Azure VM                        ║" -ForegroundColor Cyan
Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Display what will be installed
Write-Host "This script will install and configure:" -ForegroundColor Green
Write-Host "✓ PHP 8.1 with required extensions" -ForegroundColor White
Write-Host "✓ Nginx 1.21 web server" -ForegroundColor White
Write-Host "✓ MariaDB 10.11 database" -ForegroundColor White
Write-Host "✓ Composer 2.2" -ForegroundColor White
Write-Host "✓ Node.js 16.x & NPM" -ForegroundColor White
Write-Host "✓ Git, Curl, ZIP, Python3, Docker" -ForegroundColor White
Write-Host "✓ Laravel Starter application" -ForegroundColor White
Write-Host ""

if (-not $QuickSetup) {
    Write-Host "Press any key to continue or Ctrl+C to cancel..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    Write-Host ""
}

# Set execution policy
Write-Host "Setting PowerShell execution policy..." -ForegroundColor Yellow
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force

$logFile = "installation-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
$scriptDir = $PSScriptRoot

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    Add-Content -Path $logFile -Value $logEntry
    
    switch ($Level) {
        "ERROR" { Write-Host $Message -ForegroundColor Red }
        "WARNING" { Write-Host $Message -ForegroundColor Yellow }
        "SUCCESS" { Write-Host $Message -ForegroundColor Green }
        default { Write-Host $Message -ForegroundColor White }
    }
}

function Test-ScriptExists {
    param([string]$ScriptPath)
    if (-not (Test-Path $ScriptPath)) {
        Write-Log "Required script not found: $ScriptPath" "ERROR"
        Write-Log "Please ensure all scripts are in the same directory." "ERROR"
        exit 1
    }
}

try {
    Write-Log "Starting Laravel deployment automation..." "SUCCESS"
    Write-Log "Log file: $logFile" "INFO"
    
    # Step 1: Server Environment Setup
    if (-not $SkipServerSetup) {
        Write-Host ""
        Write-Host "═══ STEP 1: SERVER ENVIRONMENT SETUP ═══" -ForegroundColor Cyan
        $serverScript = Join-Path $scriptDir "setup-windows-server.ps1"
        Test-ScriptExists $serverScript
        
        Write-Log "Running server environment setup..." "INFO"
        & $serverScript
        
        if ($LASTEXITCODE -ne 0) {
            throw "Server setup failed"
        }
        Write-Log "Server environment setup completed successfully" "SUCCESS"
    } else {
        Write-Log "Skipping server environment setup" "WARNING"
    }
    
    # Step 2: Database Setup
    Write-Host ""
    Write-Host "═══ STEP 2: DATABASE CONFIGURATION ═══" -ForegroundColor Cyan
    $dbScript = Join-Path $scriptDir "setup-database.ps1"
    Test-ScriptExists $dbScript
    
    Write-Log "Setting up database..." "INFO"
    & $dbScript
    
    if ($LASTEXITCODE -ne 0) {
        throw "Database setup failed"
    }
    Write-Log "Database setup completed successfully" "SUCCESS"
    
    # Step 3: Laravel Application Deployment
    Write-Host ""
    Write-Host "═══ STEP 3: LARAVEL APPLICATION DEPLOYMENT ═══" -ForegroundColor Cyan
    $deployScript = Join-Path $scriptDir "deploy-laravel.ps1"
    Test-ScriptExists $deployScript
    
    Write-Log "Deploying Laravel application..." "INFO"
    & $deployScript -Domain $Domain
    
    if ($LASTEXITCODE -ne 0) {
        throw "Laravel deployment failed"
    }
    Write-Log "Laravel application deployed successfully" "SUCCESS"
    
    # Step 4: Nginx Configuration
    Write-Host ""
    Write-Host "═══ STEP 4: WEB SERVER CONFIGURATION ═══" -ForegroundColor Cyan
    $nginxScript = Join-Path $scriptDir "configure-nginx.ps1"
    Test-ScriptExists $nginxScript
    
    Write-Log "Configuring Nginx web server..." "INFO"
    & $nginxScript -Domain $Domain
    
    if ($LASTEXITCODE -ne 0) {
        throw "Nginx configuration failed"
    }
    Write-Log "Nginx configuration completed successfully" "SUCCESS"
    
    # Step 5: Environment Configuration
    Write-Host ""
    Write-Host "═══ STEP 5: ENVIRONMENT CONFIGURATION ═══" -ForegroundColor Cyan
    $envScript = Join-Path $scriptDir "configure-environment.ps1"
    Test-ScriptExists $envScript
    
    Write-Log "Configuring environment settings..." "INFO"
    & $envScript -AppName $AppName -AppUrl "http://$Domain"
    
    if ($LASTEXITCODE -ne 0) {
        throw "Environment configuration failed"
    }
    Write-Log "Environment configuration completed successfully" "SUCCESS"
    
    # Start Services
    Write-Host ""
    Write-Host "═══ STEP 6: STARTING SERVICES ═══" -ForegroundColor Cyan
    Write-Log "Starting application services..." "INFO"
    
    # Start MariaDB service
    $mariadbService = Get-Service -Name "MariaDB" -ErrorAction SilentlyContinue
    if ($mariadbService -and $mariadbService.Status -ne "Running") {
        Start-Service -Name "MariaDB"
        Write-Log "MariaDB service started" "SUCCESS"
    }
    
    # Check if PHP-FPM and Nginx startup scripts exist
    $startScript = "C:\webserver\start-laravel.bat"
    if (Test-Path $startScript) {
        Write-Log "Service startup script created: $startScript" "SUCCESS"
    }
    
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Green
    Write-Host "║                    INSTALLATION COMPLETE!                   ║" -ForegroundColor Green
    Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Green
    Write-Host ""
    
    Write-Host "🎉 Laravel Starter application has been successfully deployed!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Yellow
    Write-Host "1. Start the services:" -ForegroundColor White
    Write-Host "   -> Run: C:\webserver\start-laravel.bat" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "2. Access your application:" -ForegroundColor White
    Write-Host "   -> URL: http://$Domain" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "3. Default login credentials:" -ForegroundColor White
    Write-Host "   -> Email: super@admin.com" -ForegroundColor Cyan
    Write-Host "   -> Password: secret" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "4. Configure email (SendinBlue):" -ForegroundColor White
    Write-Host "   -> Read: SENDINBLUE_SETUP.md" -ForegroundColor Cyan
    Write-Host "   -> Run: .\update-env.ps1 -UpdateMail" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "📊 System Information:" -ForegroundColor Yellow
    Write-Host "   • Application: C:\webserver\laravel-app" -ForegroundColor White
    Write-Host "   • Database: laravel_starter (user: laravel_user)" -ForegroundColor White
    Write-Host "   • Web Server: Nginx + PHP-FPM" -ForegroundColor White
    Write-Host "   • Logs: $logFile" -ForegroundColor White
    Write-Host ""
    Write-Host "🔧 Management Scripts:" -ForegroundColor Yellow
    Write-Host "   • Start services: C:\webserver\start-laravel.bat" -ForegroundColor White
    Write-Host "   • Stop Nginx: C:\webserver\nginx\stop-nginx.bat" -ForegroundColor White
    Write-Host "   • Backup DB: C:\webserver\backup-database.bat" -ForegroundColor White
    Write-Host "   • Update env: .\update-env.ps1" -ForegroundColor White
    Write-Host ""
    
    Write-Log "Installation completed successfully!" "SUCCESS"
    Write-Log "Application URL: http://$Domain" "INFO"
    Write-Log "Log file saved: $logFile" "INFO"
    
} catch {
    Write-Log "Installation failed: $($_.Exception.Message)" "ERROR"
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════════════════════════╗" -ForegroundColor Red
    Write-Host "║                     INSTALLATION FAILED                     ║" -ForegroundColor Red
    Write-Host "╚══════════════════════════════════════════════════════════════╝" -ForegroundColor Red
    Write-Host ""
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host ""
    Write-Host "Troubleshooting steps:" -ForegroundColor Yellow
    Write-Host "1. Check the log file: $logFile" -ForegroundColor White
    Write-Host "2. Ensure you're running as Administrator" -ForegroundColor White
    Write-Host "3. Check your internet connection" -ForegroundColor White
    Write-Host "4. Try running individual scripts manually" -ForegroundColor White
    Write-Host "5. Check Windows Event Viewer for system errors" -ForegroundColor White
    
    exit 1
}

if (-not $QuickSetup) {
    Write-Host ""
    Write-Host "Press any key to continue..." -ForegroundColor Gray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}