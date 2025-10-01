# Pterodactyl Installer by OGQ

Simple and automated Pterodactyl Panel and Wings installation script.

## Quick Installation

### Install from GitHub:
```bash
git clone https://github.com/OGQDev/Installation-Hub.git && cd Installation-Hub && chmod +x install.sh && sudo ./install.sh
```

## What does it install?

**Panel Installation:**
- PHP 8.3 + Nginx + MariaDB + Redis
- Pterodactyl Panel (latest version)
- Let's Encrypt SSL certificate
- Automatic configuration

**Wings Installation:**
- Docker + Wings daemon
- Systemd service setup
- Firewall configuration

**phpMyAdmin (Optional):**
- Web-based database management
- Multiple themes included

## Installation Options

1. **Panel + Wings** - Complete installation on one server
2. **Panel Only** - Web panel only (for multi-server setups)
3. **Wings Only** - Game server daemon only
4. **phpMyAdmin** - Database management (requires Panel)

## Requirements

- Ubuntu 20.04+ or Debian 10+
- Root access
- Domain name (for SSL)
- Minimum 2GB RAM

## Support

Created by **OGQ** - October 2025
