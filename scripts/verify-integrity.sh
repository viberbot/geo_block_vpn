#!/bin/bash
# =============================================================================
# VPN Routing Integrity & Deep Path Validation (V6 - INTERNAL PATH)
# =============================================================================

BOLD='\033[1m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${CYAN}    🛡️  DEEP ROUTING INTEGRITY CHECK${NC}"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# 1. Control Check
HOST_IP=$(curl -s https://api.ipify.org)
echo -e "🏠 Host Public IP: ${BOLD}$HOST_IP${NC}\n"

validate_stack() {
    local region="$1"
    local gluetun="$2"
    local domain="ifconfig.me"
    local nginx_ip="172.24.0.4" # Internal Nginx IP on global_infrastructure

    echo -e "${BOLD}${YELLOW}Checking $region Stack:${NC}"

    # STEP 1: Direct Tunnel Check
    local tunnel_ip=$(docker exec "$gluetun" wget -qO- https://api.ipify.org 2>/dev/null || echo "ERROR")
    echo -n "  1. Direct Tunnel ($gluetun): "
    if [ "$tunnel_ip" == "ERROR" ] || [ "$tunnel_ip" == "$HOST_IP" ]; then echo -e "${RED}❌ LEAK OR ERROR${NC}"; else echo -e "${GREEN}✓ SECURE (IP: $tunnel_ip)${NC}"; fi

    # STEP 2: Sidecar Namespace Check
    local sidecar_ip=$(docker exec "proxy-${region,,}" curl -s https://api.ipify.org 2>/dev/null || echo "ERROR")
    echo -n "  2. Sidecar Proxy (proxy-${region,,}): "
    if [ "$sidecar_ip" == "$tunnel_ip" ]; then echo -e "${GREEN}✓ LOCKED TO TUNNEL${NC}"; else echo -e "${RED}❌ NAMESPACE MISMATCH${NC}"; fi

    # STEP 3: Full Path Check (Gateway -> Nginx -> Proxy)
    echo -n "  3. Full Path Verification: "
    local path_ip=$(docker exec vpn-gateway curl -s -k --resolve ${domain}:443:${nginx_ip} https://${domain})
    if [ "$path_ip" == "$tunnel_ip" ]; then echo -e "${GREEN}✓ PATH VERIFIED${NC}"; else echo -e "${RED}❌ ROUTING BROKEN (Received: $path_ip)${NC}"; fi
    echo ""
}

validate_stack "UK" "gluetun-uk"
validate_stack "FR" "gluetun-fr"

echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"