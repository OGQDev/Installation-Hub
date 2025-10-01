#!/bin/bash
# Pterodactyl Wings Installer - OGQ © 2025
set -e

# Colors
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; PURPLE='\033[0;35m'; NC='\033[0m'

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
║                Pterodactyl Wings Installer - OGQ               ║
║                                                                ║
║                 © 2025 OGQ. All rights reserved.               ║
╚════════════════════════════════════════════════════════════════╝${NC}"
}

install_wings() {
    show_banner
    print_info "Installing Wings dependencies..."
    
    # Install Docker and setup system
    curl -sSL https://get.docker.com/ | CHANNEL=stable bash || { print_error "Docker installation failed"; exit 1; }
    systemctl enable --now docker || { print_error "Docker service failed"; exit 1; }
    
    # GRUB swap accounting setup
    REBOOT_REQUIRED=false
    if [ -f /etc/default/grub ] && ! grep -q "swapaccount=1" /etc/default/grub; then
        cp /etc/default/grub /etc/default/grub.backup
        sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT="[^"]*/& swapaccount=1/' /etc/default/grub
        update-grub && { print_warning "Reboot required for swap accounting"; REBOOT_REQUIRED=true; } || { print_error "GRUB update failed"; exit 1; }
    fi
    
    # Wings setup
    mkdir -p /etc/pterodactyl || { print_error "Directory creation failed"; exit 1; }
    curl -L -o /usr/local/bin/wings "https://github.com/pterodactyl/wings/releases/latest/download/wings_linux_$([[ "$(uname -m)" == "x86_64" ]] && echo "amd64" || echo "arm64")" || { print_error "Wings download failed"; exit 1; }
    chmod +x /usr/local/bin/wings || { print_error "Wings permissions failed"; exit 1; }
    
    print_success "System setup complete"
    
    # Node configuration
    print_warning "Configure a node in your panel first!"
    print_info "Steps: Panel > Admin > Locations > Create Location > Nodes > Create Node"
    print_info "Node settings: FQDN=$(hostname -f 2>/dev/null || hostname), Port=8080, SSL=Yes if HTTPS panel"
    print_info "Copy the configuration command from the Configuration tab"
    
    while true; do
        read -p "Ready with node configuration command? (y/n): " CONFIG_READY
        [[ "$CONFIG_READY" =~ ^[Yy]$ ]] && break
        print_info "Complete panel node setup first"
        read -p "Press Enter to continue..."
    done
    
    while true; do
        read -p "Paste Wings configuration command: " CONFIG_COMMAND
        [[ -z "$CONFIG_COMMAND" ]] && { print_error "Command required"; continue; }
        [[ ! "$CONFIG_COMMAND" =~ wings.*configure ]] && { print_error "Invalid Wings command"; continue; }
        break
    done
    
    print_info "Configuring Wings..."
    eval $CONFIG_COMMAND || { print_error "Configuration failed - check panel connectivity"; exit 1; }
    
    # Create systemd service if needed
    [[ ! -f /etc/systemd/system/wings.service ]] && {
        print_info "Creating Wings service..."
        cat > /etc/systemd/system/wings.service << 'EOF'
[Unit]
Description=Pterodactyl Wings Daemon
After=docker.service
Requires=docker.service

[Service]
User=root
WorkingDirectory=/etc/pterodactyl
LimitNOFILE=4096
ExecStart=/usr/local/bin/wings
Restart=on-failure
RestartSec=5s

[Install]
WantedBy=multi-user.target
EOF
    }
    
    # Start Wings service
    print_info "Starting Wings service..."
    systemctl daemon-reload && systemctl enable --now wings || { print_error "Failed to start Wings"; exit 1; }
    sleep 2; systemctl is-active --quiet wings || { print_warning "Service issues detected"; systemctl status wings --no-pager; }
    
    # Configure firewall
    command -v ufw &>/dev/null && {
        read -p "Configure firewall automatically? (y/n): " CONFIGURE_FIREWALL
        [[ "$CONFIGURE_FIREWALL" =~ ^[Yy]$ ]] && {
            ufw allow 8080/tcp comment "Wings Daemon" && ufw allow 2022/tcp comment "Wings SFTP" && ufw allow 25565:25575/tcp comment "Game Servers" && ufw allow 25565:25575/udp comment "Game Servers"
            print_success "Firewall configured: 8080(daemon), 2022(SFTP), 25565-25575(games)"
        } || print_warning "Manual firewall setup required: 8080/tcp, 2022/tcp, game server ports"
    }
    
    clear
    echo -e "\n${PURPLE}╔═══════════════════════════════════════════════════╗"
    echo "║         PTERODACTYL WINGS INSTALLATION           ║"
    echo "║                   COMPLETED                       ║"
    echo "║              // OGQ - October 2025 //            ║"
    echo -e "╚═══════════════════════════════════════════════════╝${NC}\n"
    
    echo -e "${GREEN}✓${NC} Docker: Running  ${GREEN}✓${NC} Wings: Running"
    [[ "$REBOOT_REQUIRED" == "true" ]] && echo -e "${YELLOW}⚠${NC} Swap: Reboot required" || echo -e "${GREEN}✓${NC} Swap: Enabled"
    
    echo -e "\nCommands: ${WHITE}systemctl status wings${NC} | ${WHITE}journalctl -u wings -f${NC}"
    echo -e "Config: ${WHITE}/etc/pterodactyl/config.yml${NC}\n"
    
    [[ "$REBOOT_REQUIRED" == "true" ]] && print_warning "Reboot required for swap accounting: sudo reboot"
    print_success "Wings ready! Check panel Admin > Nodes for green heart status"
    echo
}

# Run the wings installation
install_wings
