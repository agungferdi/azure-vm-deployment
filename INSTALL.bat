@echo off
title Laravel Deployment for Windows Azure VM

echo.
echo ========================================
echo   Laravel Deployment Automation
echo   Windows Azure VM - One-Click Setup
echo ========================================
echo.

REM Check if running as administrator
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script must be run as Administrator!
    echo.
    echo Please right-click this file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo This will install and configure:
echo - PHP 8.1 + required extensions
echo - Nginx 1.21 web server  
echo - MariaDB 10.11 database
echo - Composer 2.2
echo - Node.js 16.x ^& NPM
echo - Git, Curl, ZIP, Python3, Docker
echo - Laravel Starter application
echo.

set /p CONFIRM="Continue with installation? (Y/N): "
if /I "%CONFIRM%" NEQ "Y" (
    echo Installation cancelled.
    pause
    exit /b 0
)

echo.
echo Starting PowerShell installation script...
echo.

REM Set PowerShell execution policy and run the master script
powershell -Command "Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force; & '.\install-all.ps1' -QuickSetup"

if %errorlevel% equ 0 (
    echo.
    echo ========================================
    echo   Installation completed successfully!
    echo ========================================
    echo.
    echo Your Laravel application is ready!
    echo.
    echo Next steps:
    echo 1. Run: C:\webserver\start-laravel.bat
    echo 2. Open browser to: http://localhost
    echo 3. Login with: super@admin.com / secret
    echo.
) else (
    echo.
    echo ========================================
    echo   Installation failed!
    echo ========================================
    echo.
    echo Please check the error messages above.
    echo You may need to run individual scripts manually.
    echo.
)

pause