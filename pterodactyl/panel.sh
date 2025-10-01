#!/bin/bash
# Pterodactyl Panel Installer - OGQ © 2025
set -e

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; PURPLE='\033[0;35m'; NC='\033[0m'

# Output functions
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
generate_password() { openssl rand -base64 32 | tr -d "=+/" | cut -c1-25; }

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
║                Pterodactyl Panel Installer - OGQ               ║
║                                                                ║
║                 © 2025 OGQ. All rights reserved.               ║
╚════════════════════════════════════════════════════════════════╝${NC}"
}

install_panel() {
    show_banner
    print_info "Installing system dependencies..."
    
    # System setup and repositories
    apt update -y && apt upgrade -y || { print_error "System update failed"; exit 1; }
    apt -y install software-properties-common curl apt-transport-https ca-certificates gnupg || { print_error "Essential packages failed"; exit 1; }
    LC_ALL=C.UTF-8 add-apt-repository -y ppa:ondrej/php || { print_error "PHP repository failed"; exit 1; }
    curl -fsSL https://packages.redis.io/gpg | gpg --dearmor -o /usr/share/keyrings/redis-archive-keyring.gpg || { print_error "Redis GPG failed"; exit 1; }
    echo "deb [signed-by=/usr/share/keyrings/redis-archive-keyring.gpg] https://packages.redis.io/deb $(lsb_release -cs) main" > /etc/apt/sources.list.d/redis.list
    apt update || { print_error "Package list update failed"; exit 1; }
    
    # Install all packages in one go
    apt -y install php8.3{,-common,-cli,-gd,-mysql,-mbstring,-bcmath,-xml,-fpm,-curl,-zip} mariadb-server nginx tar unzip git redis-server certbot python3-certbot-nginx || { print_error "Package installation failed"; exit 1; }
    curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer || { print_error "Composer installation failed"; exit 1; }
    
    print_success "System dependencies installed"
    
    # Panel setup
    print_info "Setting up Pterodactyl Panel..."
    mkdir -p /var/www/pterodactyl && cd /var/www/pterodactyl || { print_error "Directory setup failed"; exit 1; }
    curl -Lo panel.tar.gz https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz || { print_error "Panel download failed"; exit 1; }
    tar -xzf panel.tar.gz && rm panel.tar.gz || { print_error "Panel extraction failed"; exit 1; }
    chmod -R 755 storage/* bootstrap/cache/ || { print_error "Permissions failed"; exit 1; }
    
    # Database setup
    DB_PASSWORD=$(generate_password)
    PANELDB_PASSWORD=$(generate_password)
    mysql -u root <<< "CREATE USER 'pterodactyl'@'127.0.0.1' IDENTIFIED BY '$DB_PASSWORD'; CREATE USER 'paneldb'@'%' IDENTIFIED BY '$PANELDB_PASSWORD'; CREATE DATABASE panel; GRANT ALL PRIVILEGES ON panel.* TO 'pterodactyl'@'127.0.0.1' WITH GRANT OPTION; GRANT ALL PRIVILEGES ON *.* TO 'paneldb'@'%' WITH GRANT OPTION; FLUSH PRIVILEGES;" || { print_error "Database setup failed"; exit 1; }
    print_success "Database configured - Save passwords: DB: $DB_PASSWORD | Remote: $PANELDB_PASSWORD"
    
    # Panel configuration
    cp .env.example .env || { print_error "Environment copy failed"; exit 1; }
    COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader || { print_error "Composer install failed"; exit 1; }
    php artisan key:generate --force || { print_error "Key generation failed"; exit 1; }
    
    # User configuration
    read -p "Email for panel: " EGG_EMAIL
    while [[ ! "$EGG_EMAIL" =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]]; do
        read -p "Invalid email. Enter valid email: " EGG_EMAIL
    done
    
    read -p "Domain (without https://): " DOMAIN
    while [[ -z "$DOMAIN" ]]; do
        read -p "Domain cannot be empty: " DOMAIN
    done
    APP_URL="https://$DOMAIN"
    TIMEZONE=$(timedatectl show --property=Timezone --value 2>/dev/null || echo "UTC")
    
    # Panel environment setup
    php artisan p:environment:setup <<< "$EGG_EMAIL
$APP_URL
$TIMEZONE
redis
redis
redis
yes
no
127.0.0.1

6379" || { print_error "Environment setup failed"; exit 1; }
    
    # Database configuration
    php artisan p:environment:database <<< "127.0.0.1
3306
panel
pterodactyl
$DB_PASSWORD" || { print_error "Database configuration failed"; exit 1; }
    
    # Optional email configuration
    read -p "Configure email? (y/n): " SETUP_EMAIL
    if [[ "$SETUP_EMAIL" =~ ^[Yy]$ ]]; then
        read -p "SMTP Host: " SMTP_HOST
        read -p "SMTP Port [587]: " SMTP_PORT; SMTP_PORT=${SMTP_PORT:-587}
        read -p "SMTP Username: " SMTP_USER
        read -s -p "SMTP Password: " SMTP_PASS; echo
        read -p "Encryption (1=TLS, 2=SSL, 3=None) [1]: " ENC; ENC=${ENC:-1}
        case $ENC in 1) ENCRYPTION="tls";; 2) ENCRYPTION="ssl";; *) ENCRYPTION="";; esac
        read -p "From Email: " FROM_EMAIL
        read -p "From Name [Pterodactyl Panel]: " FROM_NAME; FROM_NAME=${FROM_NAME:-"Pterodactyl Panel"}
        
        php artisan p:environment:mail <<< "smtp
$SMTP_HOST
$SMTP_PORT
$SMTP_USER
$SMTP_PASS
$ENCRYPTION
$FROM_EMAIL
$FROM_NAME" || { print_error "Email configuration failed"; exit 1; }
    fi
    
    # Database migration and admin user
    php artisan migrate --seed --force || { print_error "Database migration failed"; exit 1; }
    
    read -p "Admin email: " ADMIN_EMAIL
    while [[ ! "$ADMIN_EMAIL" =~ ^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ ]]; do
        read -p "Invalid email: " ADMIN_EMAIL
    done
    
    read -p "Admin username: " ADMIN_USERNAME
    while [[ -z "$ADMIN_USERNAME" ]]; do read -p "Username required: " ADMIN_USERNAME; done
    
    read -p "Admin first name: " ADMIN_FIRSTNAME
    while [[ -z "$ADMIN_FIRSTNAME" ]]; do read -p "First name required: " ADMIN_FIRSTNAME; done
    
    read -p "Admin last name: " ADMIN_LASTNAME
    while [[ -z "$ADMIN_LASTNAME" ]]; do read -p "Last name required: " ADMIN_LASTNAME; done
    
    read -s -p "Admin password (empty=auto-generate): " ADMIN_PASSWORD; echo
    [[ -z "$ADMIN_PASSWORD" ]] && ADMIN_PASSWORD=$(generate_password) && print_warning "Generated password: $ADMIN_PASSWORD"
    
    php artisan p:user:make <<< "yes
$ADMIN_EMAIL
$ADMIN_USERNAME
$ADMIN_FIRSTNAME
$ADMIN_LASTNAME
$ADMIN_PASSWORD" || { print_error "Admin user creation failed"; exit 1; }
    
    # System configuration
    print_info "Configuring services..."
    chown -R www-data:www-data /var/www/pterodactyl/* || { print_error "File permissions failed"; exit 1; }
    (crontab -u www-data -l 2>/dev/null; echo "* * * * * php /var/www/pterodactyl/artisan schedule:run >> /dev/null 2>&1") | crontab -u www-data - || { print_error "Cron setup failed"; exit 1; }
    
    # Create queue service
    cat > /etc/systemd/system/pteroq.service <<< "[Unit]
Description=Pterodactyl Queue Worker
After=redis-server.service
[Service]
User=www-data
Group=www-data
Restart=always
ExecStart=/usr/bin/php /var/www/pterodactyl/artisan queue:work --queue=high,standard,low --sleep=3 --tries=3
StartLimitInterval=180
StartLimitBurst=30
RestartSec=5s
[Install]
WantedBy=multi-user.target"
    
    # Start services
    systemctl enable --now redis-server pteroq.service || { print_error "Service startup failed"; exit 1; }
    rm -f /etc/nginx/sites-enabled/default
    
    # SSL setup
    print_info "Setting up SSL for $DOMAIN..."
    certbot certonly --nginx -d $DOMAIN --email $EGG_EMAIL --agree-tos --no-eff-email --non-interactive || {
        print_warning "Automated SSL failed, trying DNS challenge..."
        certbot -d $DOMAIN --manual --preferred-challenges dns certonly --email $EGG_EMAIL --agree-tos --no-eff-email || { print_error "SSL setup failed"; exit 1; }
    }
    (crontab -l 2>/dev/null; echo "0 23 * * * certbot renew --quiet --deploy-hook \"systemctl restart nginx\"") | crontab - || { print_error "SSL renewal setup failed"; exit 1; }
    
    SSL_CERT_PATH="/etc/letsencrypt/live/$DOMAIN/fullchain.pem"
    SSL_KEY_PATH="/etc/letsencrypt/live/$DOMAIN/privkey.pem"
    
    # Nginx configuration
    print_info "Configuring Nginx..."
    cat > /etc/nginx/sites-available/pterodactyl.conf <<< "server {
    listen 80; server_name $DOMAIN; return 301 https://\$server_name\$request_uri;
}
server {
    listen 443 ssl http2; server_name $DOMAIN; root /var/www/pterodactyl/public; index index.php;
    access_log /var/log/nginx/pterodactyl.app-access.log; error_log /var/log/nginx/pterodactyl.app-error.log error;
    client_max_body_size 100m; client_body_timeout 120s; sendfile off;
    ssl_certificate $SSL_CERT_PATH; ssl_certificate_key $SSL_KEY_PATH; ssl_session_cache shared:SSL:10m;
    ssl_protocols TLSv1.2 TLSv1.3; ssl_ciphers \"ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:DHE-RSA-AES128-GCM-SHA256:DHE-RSA-AES256-GCM-SHA384\"; ssl_prefer_server_ciphers on;
    add_header X-Content-Type-Options nosniff; add_header X-XSS-Protection \"1; mode=block\"; add_header X-Robots-Tag none;
    add_header Content-Security-Policy \"frame-ancestors 'self'\"; add_header X-Frame-Options DENY; add_header Referrer-Policy same-origin;
    location / { try_files \$uri \$uri/ /index.php?\$query_string; }
    location ~ \.php\$ {
        fastcgi_split_path_info ^(.+\.php)(/.+)\$; fastcgi_pass unix:/run/php/php8.3-fpm.sock; fastcgi_index index.php; include fastcgi_params;
        fastcgi_param PHP_VALUE \"upload_max_filesize = 100M \\n post_max_size=100M\"; fastcgi_param SCRIPT_FILENAME \$document_root\$fastcgi_script_name;
        fastcgi_param HTTP_PROXY \"\"; fastcgi_intercept_errors off; fastcgi_buffer_size 16k; fastcgi_buffers 4 16k;
        fastcgi_connect_timeout 300; fastcgi_send_timeout 300; fastcgi_read_timeout 300; include /etc/nginx/fastcgi_params;
    }
    location ~ /\.ht { deny all; }
}" || { print_error "Nginx config failed"; exit 1; }
    
    ln -s /etc/nginx/sites-available/pterodactyl.conf /etc/nginx/sites-enabled/ || { print_error "Nginx site enable failed"; exit 1; }
    systemctl restart nginx php8.3-fpm || { print_error "Service restart failed"; exit 1; }
    
    # Save info for Wings
    cat > /tmp/pterodactyl_panel_info <<< "PANEL_URL=\"$APP_URL\"
ADMIN_EMAIL=\"$ADMIN_EMAIL\"
ADMIN_USERNAME=\"$ADMIN_USERNAME\"
ADMIN_PASSWORD=\"$ADMIN_PASSWORD\"
PANELDB_PASSWORD=\"$PANELDB_PASSWORD\"
DOMAIN=\"$DOMAIN\""
    
    clear
    show_banner
    echo ""
    print_success "Pterodactyl Panel Installation Complete!"
    echo ""
    print_info "=== ACCESS INFORMATION ==="
    print_info "Panel URL: $APP_URL"
    print_info "Admin Email: $ADMIN_EMAIL"
    print_info "Admin Username: $ADMIN_USERNAME"
    print_info "Admin Password: $ADMIN_PASSWORD"
    echo ""
    print_info "=== DATABASE INFO ==="
    print_info "Remote DB User: paneldb"
    print_info "Remote DB Password: $PANELDB_PASSWORD"
    echo ""
    print_warning "Save these credentials securely!"
    print_success "Panel ready at: $APP_URL"
}

# Run the panel installation
install_panel
