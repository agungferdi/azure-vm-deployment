# Laravel Deployment Automation for Windows Azure VM

This repository contains automation scripts to set up a complete Laravel development environment on Windows Azure VM and deploy the Laravel Starter application.

## 📋 Requirements Met

✅ **Server Environment**
- PHP 8.1
- Nginx 1.21
- MariaDB 10.11
- Composer 2.2
- Node.js 16.x & NPM
- Git, Curl, ZIP, Python3 & pip3
- Docker Desktop

✅ **Laravel Application Features**
- User registration and login
- Posts, categories, tags & comments display
- Comment addition functionality
- Forgot password feature with email
- Admin dashboard

✅ **System Configuration**
- Timezone: Asia/Jakarta
- System updates and upgrades
- Automated setup scripts

## 🚀 Quick Start

### Step 1: Clone this repository to your Windows VM

```cmd
git clone https://github.com/yourusername/laravelvm.git
cd laravelvm
```

### Step 2: Run the automated setup (as Administrator)

```powershell
# Run PowerShell as Administrator, then execute:
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
.\setup-windows-server.ps1
```

### Step 3: Deploy Laravel application

```powershell
.\deploy-laravel.ps1
```

### Step 4: Configure Nginx

```powershell
.\configure-nginx.ps1
```

### Step 5: Start the application

```cmd
C:\webserver\start-laravel.bat
```

### Step 6: Access your application

Open your browser and go to: `http://localhost`

## 📁 Script Overview

| Script | Purpose | Description |
|--------|---------|-------------|
| `setup-windows-server.ps1` | Environment Setup | Installs PHP, Nginx, MariaDB, Composer, Node.js, and other dependencies |
| `deploy-laravel.ps1` | Application Deployment | Clones Laravel Starter, installs dependencies, runs migrations |
| `configure-nginx.ps1` | Web Server Config | Sets up Nginx configuration for Laravel |
| `setup-database.ps1` | Database Setup | Configures MariaDB database and user |
| `configure-environment.ps1` | Environment Config | Creates and configures .env file |
| `update-env.ps1` | Environment Helper | Helper script to update environment variables |

## 🔧 Detailed Setup Instructions

### Prerequisites
- Windows Azure VM with Administrator access
- Internet connection for downloading packages
- At least 2GB RAM and 30GB storage

### 1. Environment Setup

The `setup-windows-server.ps1` script will:
- Set timezone to Asia/Jakarta
- Install Chocolatey package manager
- Install PHP 8.1 with required extensions
- Install Nginx 1.21
- Install MariaDB 10.11
- Install Composer, Node.js, Git, Python3, Docker
- Configure basic settings

**Run as Administrator:**
```powershell
.\setup-windows-server.ps1
```

### 2. Laravel Deployment

The `deploy-laravel.ps1` script will:
- Clone the Laravel Starter repository
- Install Composer and NPM dependencies
- Build frontend assets
- Configure environment variables
- Set up database connection
- Run database migrations and seeders

```powershell
.\deploy-laravel.ps1
```

### 3. Web Server Configuration

The `configure-nginx.ps1` script will:
- Create Nginx configuration for Laravel
- Set up PHP-FPM configuration
- Create startup scripts

```powershell
.\configure-nginx.ps1
```

### 4. Database Setup (Optional - already included in deploy script)

```powershell
.\setup-database.ps1
```

### 5. Environment Configuration (Optional - already included in deploy script)

```powershell
.\configure-environment.ps1
```

## 📧 Email Configuration (SendinBlue/Brevo)

### Step 1: Create SendinBlue Account
1. Go to [https://www.brevo.com/](https://www.brevo.com/)
2. Sign up for a free account
3. Verify your email address

### Step 2: Get SMTP Credentials
1. Log in to your dashboard
2. Go to Settings → SMTP & API
3. Generate an SMTP key
4. Note your credentials

### Step 3: Configure Laravel
```powershell
.\update-env.ps1 -UpdateMail -MailUsername "your_email@example.com" -MailPassword "your_smtp_key" -MailFromAddress "your_email@example.com"
```

## 🎯 Application Features Testing

### Default Admin Credentials
- **Email:** super@admin.com
- **Password:** secret

### Test Scenarios

1. **User Registration**
   - Go to `/register`
   - Create a new user account
   - Verify email confirmation

2. **User Login**
   - Go to `/login`
   - Login with created credentials

3. **Content Management**
   - View posts at `/posts`
   - Browse categories and tags
   - Read individual posts

4. **Comments System**
   - Open any blog post
   - Add a comment (requires login)
   - Verify comment appears

5. **Password Reset**
   - Go to `/login`
   - Click "Forgot Password"
   - Enter email address
   - Check email for reset link

## 🛠️ Troubleshooting

### Common Issues

**PHP not found in PATH**
```cmd
# Restart command prompt or add manually:
set PATH=%PATH%;C:\webserver\php
```

**MariaDB connection issues**
```powershell
# Check service status
Get-Service -Name "MariaDB"

# Restart service if needed
Restart-Service -Name "MariaDB"
```

**Nginx won't start**
```cmd
# Check for port conflicts
netstat -an | findstr :80

# Stop any conflicting services
net stop w3svc
```

**Permission errors**
```powershell
# Set proper permissions on Laravel directories
icacls "C:\webserver\laravel-app\storage" /grant "IIS_IUSRS:(OI)(CI)F" /T
icacls "C:\webserver\laravel-app\bootstrap\cache" /grant "IIS_IUSRS:(OI)(CI)F" /T
```

### Log Files
- **Nginx:** `C:\webserver\nginx\logs\error.log`
- **PHP:** `C:\webserver\php\php-fpm.log`
- **Laravel:** `C:\webserver\laravel-app\storage\logs\laravel.log`
- **MariaDB:** `C:\webserver\mariadb\data\[hostname].err`

## 🔒 Security Considerations

### Production Deployment
1. Change default passwords:
   - MariaDB root password
   - Laravel admin password
   - Database user password

2. Configure firewall rules
3. Enable HTTPS with SSL certificate
4. Set `APP_DEBUG=false` in production
5. Use environment-specific configuration

### Default Credentials (CHANGE IN PRODUCTION!)
- **MariaDB root:** root123
- **Database user:** laravel_user / laravel_pass
- **Laravel admin:** super@admin.com / secret

## 📂 Directory Structure

```
C:\webserver\
├── php\                 # PHP 8.1 installation
├── nginx\              # Nginx web server
├── mariadb\            # MariaDB database
├── laravel-app\        # Laravel application
├── backups\            # Database backups
├── start-laravel.bat   # Start services
└── temp\              # Temporary files
```

## 🔄 Maintenance Scripts

### Database Backup
```cmd
C:\webserver\backup-database.bat
```

### Database Restore
```cmd
C:\webserver\restore-database.bat
```

### Update Application
```powershell
cd C:\webserver\laravel-app
git pull origin main
composer install --no-dev --optimize-autoloader
npm install && npm run build
php artisan migrate --force
php artisan config:cache
```

## 📝 Additional Notes

### Performance Optimization
- Use `php artisan config:cache` after configuration changes
- Enable OPcache in production
- Use Redis for caching (optional)
- Optimize database queries

### Monitoring
- Monitor application logs regularly
- Set up database monitoring
- Use Laravel Telescope for debugging (development only)

### Backup Strategy
- Regular database backups
- Application file backups
- Environment configuration backups

## 🆘 Support

If you encounter issues:
1. Check the troubleshooting section
2. Review log files for errors
3. Ensure all prerequisites are met
4. Verify script execution permissions

## 📄 License

This automation script is provided as-is for educational and development purposes.

---

**Note:** This setup is optimized for development and testing. For production deployment, additional security measures and optimizations are recommended.