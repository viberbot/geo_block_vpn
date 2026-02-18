#!/bin/bash
# =============================================================================
# VPN Gateway Monitoring Script
# =============================================================================
# Displays real-time statistics about the VPN gateway operation
# =============================================================================

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

clear

while true; do
    clear
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${CYAN}          🌐 VPN GATEWAY MONITOR - $(date '+%Y-%m-%d %H:%M:%S')${NC}"
    echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
    
    # =============================================================================
    # VPN Status
    # =============================================================================
    echo -e "${BOLD}${YELLOW}📡 VPN Status:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    # Check NordVPN UK
    if ping -c 1 -W 1 172.20.0.10 &>/dev/null; then
        uk_status="${GREEN}✓ Online${NC}"
        uk_ip=$(curl -s --interface eth0 --connect-timeout 2 https://api.ipify.org 2>/dev/null || echo "N/A")
    else
        uk_status="${RED}✗ Offline${NC}"
        uk_ip="N/A"
    fi
    
    # Check NordVPN France
    if ping -c 1 -W 1 172.20.0.11 &>/dev/null; then
        fr_status="${GREEN}✓ Online${NC}"
        fr_ip=$(curl -s --interface eth0 --connect-timeout 2 https://api.ipify.org 2>/dev/null || echo "N/A")
    else
        fr_status="${RED}✗ Offline${NC}"
        fr_ip="N/A"
    fi
    
    echo -e "  UK VPN (172.20.0.10):     $uk_status"
    echo -e "  France VPN (172.20.0.11): $fr_status"
    echo ""
    
    # =============================================================================
    # Connected Clients
    # =============================================================================
    echo -e "${BOLD}${YELLOW}👥 Connected Clients:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f /etc/wireguard/wg0.conf ]; then
        wg_clients=$(wg show wg0 peers 2>/dev/null | wc -l)
        echo -e "  Active connections: ${GREEN}$wg_clients${NC}"
        echo ""
        
        if [ $wg_clients -gt 0 ]; then
            wg show wg0 | grep -A 4 "peer:" | while read -r line; do
                if [[ $line == peer:* ]]; then
                    echo -e "  ${CYAN}Client:${NC} ${line#peer: }"
                elif [[ $line == *endpoint:* ]]; then
                    echo -e "    ${line}"
                elif [[ $line == *"latest handshake"* ]]; then
                    echo -e "    ${line}"
                fi
            done
        fi
    else
        echo -e "  ${YELLOW}No WireGuard interface found${NC}"
    fi
    echo ""
    
    # =============================================================================
    # IPSet Statistics
    # =============================================================================
    echo -e "${BOLD}${YELLOW}📊 IPSet Statistics:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if command -v ipset &>/dev/null; then
        uk_count=$(ipset list uk_ips 2>/dev/null | grep -c "^[0-9]" || echo "0")
        fr_count=$(ipset list fr_ips 2>/dev/null | grep -c "^[0-9]" || echo "0")
        
        echo -e "  UK IPs (uk_ips):      ${GREEN}$uk_count${NC} entries"
        echo -e "  France IPs (fr_ips):  ${GREEN}$fr_count${NC} entries"
    else
        echo -e "  ${YELLOW}ipset not available${NC}"
    fi
    echo ""
    
    # =============================================================================
    # Traffic Statistics
    # =============================================================================
    echo -e "${BOLD}${YELLOW}📈 Traffic Statistics:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if command -v iptables &>/dev/null; then
        # Get packet counts from mangle table
        uk_packets=$(iptables -t mangle -L PREROUTING -v -n 2>/dev/null | grep "MARK.*set.*0x1" | awk '{print $1}' || echo "0")
        fr_packets=$(iptables -t mangle -L PREROUTING -v -n 2>/dev/null | grep "MARK.*set.*0x2" | awk '{print $1}' || echo "0")
        
        echo -e "  UK-routed packets:    ${GREEN}$uk_packets${NC}"
        echo -e "  FR-routed packets:    ${GREEN}$fr_packets${NC}"
    else
        echo -e "  ${YELLOW}iptables not available${NC}"
    fi
    echo ""
    
    # =============================================================================
    # Routing Tables
    # =============================================================================
    echo -e "${BOLD}${YELLOW}🛣️  Routing Tables:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    echo -e "  ${MAGENTA}UK VPN Table:${NC}"
    ip route show table uk_vpn 2>/dev/null | sed 's/^/    /' || echo "    Not configured"
    
    echo -e "  ${MAGENTA}France VPN Table:${NC}"
    ip route show table fr_vpn 2>/dev/null | sed 's/^/    /' || echo "    Not configured"
    echo ""
    
    # =============================================================================
    # System Resources
    # =============================================================================
    echo -e "${BOLD}${YELLOW}💻 System Resources:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    # CPU and Memory
    if command -v top &>/dev/null; then
        cpu_usage=$(top -bn1 | grep "CPU:" | awk '{print $2}' | sed 's/%//' || echo "N/A")
        mem_usage=$(free -m | awk 'NR==2{printf "%.1f%%", $3*100/$2 }' || echo "N/A")
        
        echo -e "  CPU Usage:  ${GREEN}$cpu_usage${NC}"
        echo -e "  Memory:     ${GREEN}$mem_usage${NC}"
    fi
    
    # Disk usage
    if [ -d /config ]; then
        disk_usage=$(df -h /config 2>/dev/null | awk 'NR==2{print $5}' || echo "N/A")
        echo -e "  Disk (/config): ${GREEN}$disk_usage${NC}"
    fi
    echo ""
    
    # =============================================================================
    # Recent DNS Resolutions
    # =============================================================================
    echo -e "${BOLD}${YELLOW}🔍 Recent DNS Activity:${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    if [ -f /config/logs/dns-resolution.log ]; then
        tail -n 3 /config/logs/dns-resolution.log | sed 's/^/  /'
    else
        echo -e "  ${YELLOW}No DNS log file found${NC}"
    fi
    echo ""
    
    echo -e "${CYAN}Press Ctrl+C to exit | Refreshing every 5 seconds...${NC}"
    
    sleep 5
done

