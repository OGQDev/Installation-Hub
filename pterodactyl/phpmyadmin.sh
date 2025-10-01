#!/bin/bash
# Pterodactyl phpMyAdmin Installer - OGQ © 2025
set -e

# phpMyAdmin version
PHPMYADMIN="5.2.2"

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; PURPLE='\033[0;35m'; WHITE='\033[1;37m'; NC='\033[0m'

# Output functions
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }

# Banner
show_banner() {
    clear
    echo -e "\033[0;35m╔════════════════════════════════════════════════════════════════╗
║     ██████╗  ██████╗  ██████╗     ██████╗ ████████╗███████╗    ║
║    ██╔═══██╗██╔════╝ ██╔═══██╗    ██╔══██╗╚══██╔══╝██╔════╝    ║
║    ██║   ██║██║  ███╗██║   ██║    ██████╔╝   ██║   █████╗      ║
║    ██║   ██║██║   ██║██║▄▄ ██║    ██╔═══╝    ██║   ██╔══╝      ║
║    ╚██████╔╝╚██████╔╝╚██████╔╝    ██║        ██║   ███████╗    ║
║     ╚═════╝  ╚═════╝  ╚══▀▀═╝     ╚═╝        ╚═╝   ╚══════╝    ║
║              Pterodactyl phpMyAdmin Installer - OGQ            ║
║                                                                ║
║                 © 2025 OGQ. All rights reserved.               ║
╚════════════════════════════════════════════════════════════════╝${NC}"
}

install_phpmyadmin() {
    show_banner
    
    # Check if Pterodactyl Panel is installed
    [[ ! -d "/var/www/pterodactyl" ]] && { print_error "Pterodactyl Panel not found. Install Panel first!"; exit 1; }
    print_success "Pterodactyl Panel detected"
    
    print_info "Installing phpMyAdmin ${PHPMYADMIN}..."
    
    # Navigate and clean existing installation
    cd /var/www/pterodactyl/public || { print_error "Failed to access pterodactyl directory"; exit 1; }
    [[ -d "phpmyadmin" ]] && { print_info "Removing existing phpMyAdmin..."; rm -rf phpmyadmin; }
    
    # Download and extract phpMyAdmin
    print_info "Downloading phpMyAdmin ${PHPMYADMIN}..."
    wget -q https://files.phpmyadmin.net/phpMyAdmin/${PHPMYADMIN}/phpMyAdmin-${PHPMYADMIN}-all-languages.zip || { print_error "phpMyAdmin download failed"; exit 1; }
    unzip -q phpMyAdmin-${PHPMYADMIN}-all-languages.zip || { print_error "Extraction failed"; exit 1; }
    mv phpMyAdmin-${PHPMYADMIN}-all-languages phpmyadmin || { print_error "Directory rename failed"; exit 1; }
    rm -f phpMyAdmin-${PHPMYADMIN}-all-languages.zip
    
    # Install themes
    print_info "Installing phpMyAdmin themes..."
    cd /var/www/pterodactyl/public/phpmyadmin/themes || { print_error "Themes directory access failed"; exit 1; }
    
    # Boodark theme
    wget -q https://files.phpmyadmin.net/themes/boodark/1.1.0/boodark-1.1.0.zip && unzip -q boodark-1.1.0.zip && rm -f boodark-1.1.0.zip || print_warning "Boodark theme installation failed"
    
    # Blueberry theme  
    wget -q https://files.phpmyadmin.net/themes/blueberry/1.1.0/blueberry-1.1.0.zip && unzip -q blueberry-1.1.0.zip && rm -f blueberry-1.1.0.zip || print_warning "Blueberry theme installation failed"
    
    # Darkwolf theme
    wget -q https://files.phpmyadmin.net/themes/darkwolf/5.2/darkwolf-5.2.zip && unzip -q darkwolf-5.2.zip && rm -f darkwolf-5.2.zip || print_warning "Darkwolf theme installation failed"
    
    # Configure phpMyAdmin
    print_info "Configuring phpMyAdmin..."
    cd /var/www/pterodactyl/public/phpmyadmin || { print_error "phpMyAdmin directory access failed"; exit 1; }
    
    SERVER_IP=$(curl -s http://checkip.amazonaws.com 2>/dev/null || echo "localhost")
    BOWFISH=$(cat /dev/urandom | tr -dc 'a-zA-Z0-9' | fold -w 34 | head -n 1)
    
    cat > /var/www/pterodactyl/public/phpmyadmin/config.inc.php << EOF
<?php
/* Servers configuration */
\$i = 0;
/* Server: MariaDB [1] */
\$i++;
\$cfg['Servers'][\$i]['verbose'] = 'MariaDB';
\$cfg['Servers'][\$i]['host'] = '${SERVER_IP}';
\$cfg['Servers'][\$i]['port'] = '';
\$cfg['Servers'][\$i]['socket'] = '';
\$cfg['Servers'][\$i]['auth_type'] = 'cookie';
\$cfg['Servers'][\$i]['user'] = 'root';
\$cfg['Servers'][\$i]['password'] = '';
/* End of servers configuration */
\$cfg['blowfish_secret'] = '${BOWFISH}';
\$cfg['DefaultLang'] = 'en';
\$cfg['ServerDefault'] = 1;
\$cfg['UploadDir'] = '';
\$cfg['SaveDir'] = '';
\$cfg['CaptchaLoginPublicKey'] = '6LcJcjwUAAAAAO_Xqjrtj9wWufUpYRnK6BW8lnfn';
\$cfg['CaptchaLoginPrivateKey'] = '6LcJcjwUAAAAALOcDJqAEYKTDhwELCkzUkNDQ0J5';
?>
EOF
    
    # Set permissions
    print_info "Setting permissions..."
    chown -R www-data:www-data /var/www/pterodactyl || { print_error "Permission setting failed"; exit 1; }
    
    # Installation complete
    clear
    echo -e "\n${PURPLE}╔═══════════════════════════════════════════════════╗"
    echo "║         PHPMYADMIN INSTALLATION COMPLETED         ║"
    echo "║                                                   ║"
    echo "║          © 2025 OGQ. All rights reserved.         ║"
    echo -e "║                                                   ║"
    echo -e "╚═══════════════════════════════════════════════════╝${NC}\n"
    
    echo -e "${GREEN}✓${NC} phpMyAdmin ${PHPMYADMIN}: Installed"
    echo -e "${GREEN}✓${NC} Themes: Boodark, Blueberry, Darkwolf"
    echo -e "${GREEN}✓${NC} Configuration: Complete"
    echo -e "${GREEN}✓${NC} Permissions: Set"
    
    echo -e "\n${WHITE}Access phpMyAdmin:${NC}"
    echo -e "URL: ${GREEN}https://your-domain.com/phpmyadmin${NC}"
    echo -e "Login: Use your MariaDB root credentials"
    
    print_success "phpMyAdmin ready for use!"
    echo
}

# Run phpMyAdmin installation
install_phpmyadmin
