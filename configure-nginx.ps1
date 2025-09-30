# Nginx Configuration Script for Laravel
# This script configures Nginx to serve the Laravel application

param(
    [string]$Domain = "localhost",
    [string]$ProjectPath = "C:\webserver\laravel-app"
)

# Ensure script runs with administrator privileges
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator"))
{
    Write-Host "This script requires Administrator privileges. Please run as Administrator." -ForegroundColor Red
    pause
    exit 1
}

Write-Host "=== Nginx Configuration Setup ===" -ForegroundColor Green
Write-Host "Configuring Nginx for Laravel application..." -ForegroundColor Yellow

$BaseDir = "C:\webserver"
$NginxDir = "$BaseDir\nginx"
$PHPDir = "$BaseDir\php"

# Create nginx.conf
$nginxConf = @"
worker_processes auto;
error_log logs/error.log;
pid logs/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include       mime.types;
    default_type  application/octet-stream;

    log_format  main  '`$remote_addr - `$remote_user [`$time_local] "`$request" '
                      '`$status `$body_bytes_sent "`$http_referer" '
                      '"`$http_user_agent" "`$http_x_forwarded_for"';

    access_log  logs/access.log  main;

    sendfile        on;
    tcp_nopush      on;
    tcp_nodelay     on;
    keepalive_timeout  65;
    types_hash_max_size 2048;

    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied expired no-cache no-store private auth;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/x-javascript
        application/xml+rss
        application/javascript
        application/json;

    include sites-enabled/*.conf;
}
"@

$nginxConf | Out-File -FilePath "$NginxDir\conf\nginx.conf" -Encoding UTF8

# Create sites-enabled directory
New-Item -ItemType Directory -Force -Path "$NginxDir\conf\sites-enabled"

# Create Laravel site configuration
$laravelConf = @"
server {
    listen 80;
    server_name $Domain www.$Domain;
    root $($ProjectPath.Replace('\','/'))/public;

    add_header X-Frame-Options "SAMEORIGIN";
    add_header X-Content-Type-Options "nosniff";

    index index.php;

    charset utf-8;

    location / {
        try_files `$uri `$uri/ /index.php?`$query_string;
    }

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    error_page 404 /index.php;

    location ~ \.php`$ {
        fastcgi_pass 127.0.0.1:9000;
        fastcgi_param SCRIPT_FILENAME `$realpath_root`$fastcgi_script_name;
        include fastcgi_params;
        fastcgi_read_timeout 300;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }

    # Handle static assets
    location ~* \.(css|js|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        try_files `$uri =404;
    }
}
"@

$laravelConf | Out-File -FilePath "$NginxDir\conf\sites-enabled\laravel.conf" -Encoding UTF8

# Create PHP-FPM configuration for Windows
$phpFpmConf = @"
[global]
pid = $($PHPDir.Replace('\','/'))/php-fpm.pid
error_log = $($PHPDir.Replace('\','/'))/php-fpm.log

[www]
listen = 127.0.0.1:9000
listen.owner = nobody
listen.group = nobody
listen.mode = 0660

user = nobody
group = nobody

pm = dynamic
pm.max_children = 5
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3

chdir = /
"@

$phpFpmConf | Out-File -FilePath "$PHPDir\php-fpm.conf" -Encoding UTF8

# Create batch file to start PHP-FPM
$phpFpmBat = @"
@echo off
echo Starting PHP-FPM...
cd /d "$PHPDir"
php-fpm.exe -y php-fpm.conf -F
"@

$phpFpmBat | Out-File -FilePath "$PHPDir\start-php-fpm.bat" -Encoding ASCII

# Create batch file to start Nginx
$nginxBat = @"
@echo off
echo Starting Nginx...
cd /d "$NginxDir"
nginx.exe
echo Nginx started successfully
"@

$nginxBat | Out-File -FilePath "$NginxDir\start-nginx.bat" -Encoding ASCII

# Create batch file to stop Nginx
$nginxStopBat = @"
@echo off
echo Stopping Nginx...
cd /d "$NginxDir"
nginx.exe -s quit
echo Nginx stopped successfully
"@

$nginxStopBat | Out-File -FilePath "$NginxDir\stop-nginx.bat" -Encoding ASCII

# Create start-all script
$startAllBat = @"
@echo off
echo Starting Laravel development environment...

echo Starting PHP-FPM...
start "PHP-FPM" /min cmd /c "$PHPDir\start-php-fpm.bat"

timeout /t 3

echo Starting Nginx...
cd /d "$NginxDir"
nginx.exe

echo.
echo Laravel application is now running!
echo Visit: http://$Domain
echo.
echo To stop the services:
echo - Run: $NginxDir\stop-nginx.bat
echo - Close the PHP-FPM window
echo.

pause
"@

$startAllBat | Out-File -FilePath "$BaseDir\start-laravel.bat" -Encoding ASCII

Write-Host "=== Nginx Configuration Complete ===" -ForegroundColor Green
Write-Host "Configuration files created:" -ForegroundColor Yellow
Write-Host "- Nginx config: $NginxDir\conf\nginx.conf" -ForegroundColor White
Write-Host "- Laravel site: $NginxDir\conf\sites-enabled\laravel.conf" -ForegroundColor White
Write-Host "- PHP-FPM config: $PHPDir\php-fpm.conf" -ForegroundColor White
Write-Host "- Start script: $BaseDir\start-laravel.bat" -ForegroundColor White

Write-Host ""
Write-Host "To start the Laravel application:" -ForegroundColor Green
Write-Host "1. Run: $BaseDir\start-laravel.bat" -ForegroundColor Yellow
Write-Host "2. Open browser to: http://$Domain" -ForegroundColor Yellow

pause