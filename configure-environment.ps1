# Environment Configuration Script for Laravel
# This script creates and configures the .env file for the Laravel application

param(
    [string]$ProjectPath = "C:\webserver\laravel-app",
    [string]$AppName = "Laravel Starter",
    [string]$AppUrl = "http://localhost",
    [string]$DatabaseName = "laravel_starter",
    [string]$DatabaseUser = "laravel_user",
    [string]$DatabasePassword = "laravel_pass",
    [string]$MailFromAddress = "your_email@example.com",
    [string]$MailFromName = "Laravel Starter",
    [string]$MailUsername = "",
    [string]$MailPassword = ""
)

Write-Host "=== Laravel Environment Configuration ===" -ForegroundColor Green
Write-Host "Configuring Laravel .env file..." -ForegroundColor Yellow

if (-not (Test-Path $ProjectPath)) {
    Write-Host "Project directory not found: $ProjectPath" -ForegroundColor Red
    Write-Host "Please run deploy-laravel.ps1 first." -ForegroundColor Red
    exit 1
}

$envPath = "$ProjectPath\.env"

# Create comprehensive .env configuration
$envContent = @"
APP_NAME="$AppName"
APP_ENV=production
APP_KEY=
APP_DEBUG=false
APP_URL=$AppUrl

LOG_CHANNEL=stack
LOG_DEPRECATIONS_CHANNEL=null
LOG_LEVEL=debug

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=$DatabaseName
DB_USERNAME=$DatabaseUser
DB_PASSWORD=$DatabasePassword

BROADCAST_DRIVER=log
CACHE_DRIVER=file
FILESYSTEM_DISK=local
QUEUE_CONNECTION=sync
SESSION_DRIVER=file
SESSION_LIFETIME=120

MEMCACHED_HOST=127.0.0.1

REDIS_HOST=127.0.0.1
REDIS_PASSWORD=null
REDIS_PORT=6379

MAIL_MAILER=smtp
MAIL_HOST=smtp-relay.sendinblue.com
MAIL_PORT=587
MAIL_USERNAME=$MailUsername
MAIL_PASSWORD=$MailPassword
MAIL_ENCRYPTION=tls
MAIL_FROM_ADDRESS=$MailFromAddress
MAIL_FROM_NAME="$MailFromName"

AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_DEFAULT_REGION=us-east-1
AWS_BUCKET=
AWS_USE_PATH_STYLE_ENDPOINT=false

PUSHER_APP_ID=
PUSHER_APP_KEY=
PUSHER_APP_SECRET=
PUSHER_HOST=
PUSHER_PORT=443
PUSHER_SCHEME=https
PUSHER_APP_CLUSTER=mt1

VITE_PUSHER_APP_KEY="`${PUSHER_APP_KEY}"
VITE_PUSHER_HOST="`${PUSHER_HOST}"
VITE_PUSHER_PORT="`${PUSHER_PORT}"
VITE_PUSHER_SCHEME="`${PUSHER_SCHEME}"
VITE_PUSHER_APP_CLUSTER="`${PUSHER_APP_CLUSTER}"

# Laravel Starter specific configurations
DISABLE_MODULE_SETTING=false
DISABLE_MODULE_ARTICLE=false
DISABLE_MODULE_BLOG=false

# File upload settings
MAX_FILE_SIZE=10240

# Backup settings
BACKUP_ARCHIVE_PASSWORD=
BACKUP_MAIL_ADDRESS=$MailFromAddress

# Social login settings (optional)
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_REDIRECT_URL="`${APP_URL}/auth/google/callback"

FACEBOOK_CLIENT_ID=
FACEBOOK_CLIENT_SECRET=
FACEBOOK_REDIRECT_URL="`${APP_URL}/auth/facebook/callback"

GITHUB_CLIENT_ID=
GITHUB_CLIENT_SECRET=
GITHUB_REDIRECT_URL="`${APP_URL}/auth/github/callback"

# reCAPTCHA settings (optional)
RECAPTCHA_SITE_KEY=
RECAPTCHA_SECRET_KEY=

# Analytics (optional)
GOOGLE_ANALYTICS_ID=

# Payment gateway settings (optional)
STRIPE_KEY=
STRIPE_SECRET=

PAYPAL_CLIENT_ID=
PAYPAL_CLIENT_SECRET=
PAYPAL_MODE=sandbox
"@

# Write the .env file
$envContent | Out-File -FilePath $envPath -Encoding UTF8

Write-Host ".env file created successfully!" -ForegroundColor Green

# Generate application key if artisan is available
$PHPDir = "C:\webserver\php"
if (Test-Path "$PHPDir\php.exe") {
    Write-Host "Generating application key..." -ForegroundColor Yellow
    Set-Location $ProjectPath
    & "$PHPDir\php.exe" artisan key:generate --force
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Application key generated successfully!" -ForegroundColor Green
    }
}

# Create environment configuration helper script
$configHelper = @"
# Laravel Environment Configuration Helper
# This script helps you update common environment variables

param(
    [Parameter(HelpMessage="Update SendinBlue/Brevo SMTP settings")]
    [switch]`$UpdateMail,
    
    [Parameter(HelpMessage="SMTP username (email)")]
    [string]`$MailUsername,
    
    [Parameter(HelpMessage="SMTP password/API key")]
    [string]`$MailPassword,
    
    [Parameter(HelpMessage="From email address")]
    [string]`$MailFromAddress,
    
    [Parameter(HelpMessage="Update application URL")]
    [string]`$AppUrl,
    
    [Parameter(HelpMessage="Set debug mode")]
    [bool]`$Debug = `$false
)

`$ProjectPath = "$ProjectPath"
`$envPath = "`$ProjectPath\.env"

if (-not (Test-Path `$envPath)) {
    Write-Host ".env file not found at: `$envPath" -ForegroundColor Red
    exit 1
}

`$envContent = Get-Content `$envPath

if (`$UpdateMail) {
    if (`$MailUsername) {
        `$envContent = `$envContent -replace "MAIL_USERNAME=.*", "MAIL_USERNAME=`$MailUsername"
        Write-Host "Updated MAIL_USERNAME" -ForegroundColor Green
    }
    
    if (`$MailPassword) {
        `$envContent = `$envContent -replace "MAIL_PASSWORD=.*", "MAIL_PASSWORD=`$MailPassword"
        Write-Host "Updated MAIL_PASSWORD" -ForegroundColor Green
    }
    
    if (`$MailFromAddress) {
        `$envContent = `$envContent -replace "MAIL_FROM_ADDRESS=.*", "MAIL_FROM_ADDRESS=`$MailFromAddress"
        Write-Host "Updated MAIL_FROM_ADDRESS" -ForegroundColor Green
    }
}

if (`$AppUrl) {
    `$envContent = `$envContent -replace "APP_URL=.*", "APP_URL=`$AppUrl"
    Write-Host "Updated APP_URL to: `$AppUrl" -ForegroundColor Green
}

if (`$PSBoundParameters.ContainsKey('Debug')) {
    `$debugValue = if (`$Debug) { "true" } else { "false" }
    `$envContent = `$envContent -replace "APP_DEBUG=.*", "APP_DEBUG=`$debugValue"
    Write-Host "Updated APP_DEBUG to: `$debugValue" -ForegroundColor Green
}

# Save the updated content
`$envContent | Set-Content `$envPath

Write-Host "Environment configuration updated successfully!" -ForegroundColor Green
Write-Host "Remember to clear cache if the application is running:" -ForegroundColor Yellow
Write-Host "php artisan config:clear" -ForegroundColor Yellow
Write-Host "php artisan cache:clear" -ForegroundColor Yellow
"@

$configHelper | Out-File -FilePath "/Users/ferdiansyahmuhammadagung/Projects/laravelvm/update-env.ps1" -Encoding UTF8

# Create SendinBlue setup instructions
$sendinblueInstructions = @"
# SendinBlue (Brevo) SMTP Configuration Instructions

## Step 1: Create SendinBlue Account
1. Go to https://www.sendinblue.com/ (now https://www.brevo.com/)
2. Sign up for a free account
3. Verify your email address

## Step 2: Get SMTP Credentials
1. Log in to your SendinBlue dashboard
2. Go to Settings > SMTP & API
3. Generate an SMTP key
4. Note down your credentials:
   - SMTP Server: smtp-relay.sendinblue.com
   - Port: 587
   - Username: Your email address
   - Password: The generated SMTP key

## Step 3: Configure Laravel
Run the following command to update your mail settings:

```powershell
.\update-env.ps1 -UpdateMail -MailUsername "your_email@example.com" -MailPassword "your_smtp_key" -MailFromAddress "your_email@example.com"
```

## Step 4: Test Email Configuration
1. Access your Laravel application
2. Try the "Forgot Password" feature
3. Check that emails are being sent

## Troubleshooting
- Make sure your SendinBlue account is verified
- Check the SMTP key is correctly copied
- Verify the from address is authorized in SendinBlue
- Check Laravel logs for any error messages

## Alternative Mail Services
You can also use other SMTP services by updating these settings in .env:
- Gmail: smtp.gmail.com:587
- Outlook: smtp-mail.outlook.com:587
- Yahoo: smtp.mail.yahoo.com:587
"@

$sendinblueInstructions | Out-File -FilePath "/Users/ferdiansyahmuhammadagung/Projects/laravelvm/SENDINBLUE_SETUP.md" -Encoding UTF8

Write-Host "=== Environment Configuration Complete ===" -ForegroundColor Green
Write-Host "Files created:" -ForegroundColor Yellow
Write-Host "- .env file: $envPath" -ForegroundColor White
Write-Host "- Update script: .\update-env.ps1" -ForegroundColor White
Write-Host "- SendinBlue guide: .\SENDINBLUE_SETUP.md" -ForegroundColor White

Write-Host ""
Write-Host "Next steps:" -ForegroundColor Green
Write-Host "1. Configure your SendinBlue SMTP credentials using update-env.ps1" -ForegroundColor Yellow
Write-Host "2. Update APP_URL if accessing from a different domain" -ForegroundColor Yellow
Write-Host "3. Clear Laravel cache after configuration changes" -ForegroundColor Yellow

pause