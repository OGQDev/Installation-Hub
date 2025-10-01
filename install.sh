#!/bin/bash
# Installation Hub - OGQ © 2025
# Version 1.0.0
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
NC='\033[0m' # No Color

# Functions for colored output
print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Banner
show_banner() {
    clear
    echo -e "\033[0;35m"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                                                                ║"
    echo "║     ██████╗  ██████╗  ██████╗     ██████╗ ████████╗███████╗    ║"
    echo "║    ██╔═══██╗██╔════╝ ██╔═══██╗    ██╔══██╗╚══██╔══╝██╔════╝    ║"
    echo "║    ██║   ██║██║  ███╗██║   ██║    ██████╔╝   ██║   █████╗      ║"
    echo "║    ██║   ██║██║   ██║██║▄▄ ██║    ██╔═══╝    ██║   ██╔══╝      ║"
    echo "║    ╚██████╔╝╚██████╔╝╚██████╔╝    ██║        ██║   ███████╗    ║"
    echo "║     ╚═════╝  ╚═════╝  ╚══▀▀═╝     ╚═╝        ╚═╝   ╚══════╝    ║"
    echo "║                                                                ║"
    echo "║                      OGQ Installation Hub                      ║"
    echo "║                                                                ║"
    echo "║                © 2025 OGQ. All rights reserved.                ║"
    echo "║                                                                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

# Main menu
show_main_menu() {
    echo ""
    echo "Please select a category:"
    echo ""
    echo "1) Pterodactyl"
    echo "2) Under Development"
    echo "3) Exit"
    echo ""
}

# Pterodactyl submenu
show_pterodactyl_menu() {
    echo ""
    echo "Pterodactyl Installation Options:"
    echo ""
    echo "1) Panel + Wings (Full Installation)"
    echo "2) Panel Only"
    echo "3) Wings Only"
    echo "4) phpMyAdmin (Requires Panel)"
    echo "5) Back to Main Menu"
    echo ""
}

# Pterodactyl installations
install_pterodactyl_full() {
    print_info "Starting Panel + Wings installation..."
    
    # Check if scripts exist
    if [ ! -f "./pterodactyl/panel.sh" ] || [ ! -f "./pterodactyl/wings.sh" ]; then
        print_error "Required installation scripts not found!"
        print_error "Please ensure panel.sh and wings.sh are in the pterodactyl directory."
        exit 1
    fi
    
    # Run panel installation first
    print_info "=== Phase 1: Installing Panel ==="
    chmod +x ./pterodactyl/panel.sh
    ./pterodactyl/panel.sh
    
    # Store panel credentials for Wings setup
    if [ -f "/tmp/pterodactyl_panel_info" ]; then
        source /tmp/pterodactyl_panel_info
        
        echo ""
        print_info "=== Phase 2: Panel Installation Complete ==="
        print_info "Panel URL: $PANEL_URL"
        print_info "Admin Email: $ADMIN_EMAIL"
        print_info "Admin Username: $ADMIN_USERNAME"
        print_info "Admin Password: $ADMIN_PASSWORD"
        echo ""
        print_info "Please configure a node in your panel before proceeding with Wings installation."
        read -p "Press Enter when ready to install Wings..."
    fi
    
    # Run wings installation
    print_info "=== Phase 3: Installing Wings ==="
    chmod +x ./pterodactyl/wings.sh
    ./pterodactyl/wings.sh
    
    print_success "Full Pterodactyl installation completed!"
}

install_pterodactyl_panel() {
    print_info "Starting Panel installation..."
    
    if [ ! -f "./pterodactyl/panel.sh" ]; then
        print_error "panel.sh not found in pterodactyl directory!"
        exit 1
    fi
    
    chmod +x ./pterodactyl/panel.sh
    ./pterodactyl/panel.sh
}

install_pterodactyl_wings() {
    print_info "Starting Wings installation..."
    
    if [ ! -f "./pterodactyl/wings.sh" ]; then
        print_error "wings.sh not found in pterodactyl directory!"
        exit 1
    fi
    
    chmod +x ./pterodactyl/wings.sh
    ./pterodactyl/wings.sh
}

install_pterodactyl_phpmyadmin() {
    print_info "Starting phpMyAdmin installation..."
    
    if [ ! -f "./pterodactyl/phpmyadmin.sh" ]; then
        print_error "phpmyadmin.sh not found in pterodactyl directory!"
        exit 1
    fi
    
    chmod +x ./pterodactyl/phpmyadmin.sh
    ./pterodactyl/phpmyadmin.sh
}

# Under development menu
show_under_development() {
    clear
    echo -e "\033[0;35m"
    echo "╔════════════════════════════════════════════════════════════════╗"
    echo "║                                                                ║"
    echo "║     ██████╗  ██████╗  ██████╗     ██████╗ ████████╗███████╗    ║"
    echo "║    ██╔═══██╗██╔════╝ ██╔═══██╗    ██╔══██╗╚══██╔══╝██╔════╝    ║"
    echo "║    ██║   ██║██║  ███╗██║   ██║    ██████╔╝   ██║   █████╗      ║"
    echo "║    ██║   ██║██║   ██║██║▄▄ ██║    ██╔═══╝    ██║   ██╔══╝      ║"
    echo "║    ╚██████╔╝╚██████╔╝╚██████╔╝    ██║        ██║   ███████╗    ║"
    echo "║     ╚═════╝  ╚═════╝  ╚══▀▀═╝     ╚═╝        ╚═╝   ╚══════╝    ║"
    echo "║                                                                ║"
    echo "║                      OGQ Installation Hub                      ║"
    echo "║                                                                ║"
    echo "║               This section is under development.               ║"
    echo "║                                                                ║"
    echo "║                © 2025 OGQ. All rights reserved.                ║"
    echo "║                                                                ║"
    echo "╚════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    read -p "Press Enter to return to main menu..."
}

# Main script execution
main() {
    while true; do
        show_banner
        show_main_menu
        read -p "Enter your choice (1-3): " main_choice
        
        case $main_choice in
            1)
                while true; do
                    show_banner
                    show_pterodactyl_menu
                    read -p "Enter your choice (1-5): " ptero_choice
                    
                    case $ptero_choice in
                        1)
                            install_pterodactyl_full
                            read -p "Press Enter to continue..."
                            break
                            ;;
                        2)
                            install_pterodactyl_panel
                            read -p "Press Enter to continue..."
                            break
                            ;;
                        3)
                            install_pterodactyl_wings
                            read -p "Press Enter to continue..."
                            break
                            ;;
                        4)
                            install_pterodactyl_phpmyadmin
                            read -p "Press Enter to continue..."
                            break
                            ;;
                        5)
                            break
                            ;;
                        *)
                            print_error "Invalid option. Please select 1, 2, 3, 4, or 5."
                            sleep 2
                            ;;
                    esac
                done
                ;;
            2)
                show_under_development
                ;;
            3)
                print_info "Exiting OGQ Installation Hub..."
                exit 0
                ;;
            *)
                print_error "Invalid option. Please select 1, 2, or 3."
                sleep 2
                ;;
        esac
    done
}

# Run main function
main "$@"
