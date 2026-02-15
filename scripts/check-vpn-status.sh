#!/bin/bash
# =============================================================================
# Check VPN Status Script
# =============================================================================
# Checks the status and public IP of each VPN endpoint
# =============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 VPN Endpoint Status Check"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

check_vpn() {
    local name="$1"
    local container="$2"
    local expected_country="$3"
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "🌍 $name"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    # Check if container is running
    if ! docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
        echo -e "Status:     ${RED}✗ Container not running${NC}"
        echo ""
        return 1
    fi
    
    echo -e "Status:     ${GREEN}✓ Running${NC}"
    
    # Get public IP
    echo -n "Public IP:  "
    public_ip=$(docker exec "$container" curl -s --connect-timeout 5 https://api.ipify.org 2>/dev/null)
    if [ -n "$public_ip" ]; then
        echo -e "${GREEN}$public_ip${NC}"
    else
        echo -e "${RED}Failed to retrieve${NC}"
    fi
    
    # Get location info
    echo -n "Location:   "
    location=$(docker exec "$container" curl -s --connect-timeout 5 "https://ipapi.co/${public_ip}/json" 2>/dev/null | \
               grep -o '"country_name":"[^"]*' | cut -d'"' -f4)
    if [ -n "$location" ]; then
        if [[ "$location" == *"$expected_country"* ]]; then
            echo -e "${GREEN}$location ✓${NC}"
        else
            echo -e "${YELLOW}$location (expected: $expected_country)${NC}"
        fi
    else
        echo -e "${YELLOW}Unknown${NC}"
    fi
    
    # Check Gluetun status (via healthcheck port)
    echo -n "VPN Status: "
    if docker exec "$container" curl -s --connect-timeout 2 http://localhost:9999/health &>/dev/null; then
        echo -e "${GREEN}Connected ✓${NC}"
    else
        echo -e "${RED}Disconnected or Healthcheck Failed${NC}"
    fi
    
    echo ""
}

# Check each VPN endpoint
check_vpn "UK VPN (Gluetun)" "gluetun-uk" "United Kingdom"
check_vpn "France VPN (Gluetun)" "gluetun-fr" "France"

# Additional network checks
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔗 Network Connectivity"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check proxy-master can reach VPN containers
echo -n "Proxy Master → UK VPN:      "
if docker exec proxy-master ping -c 1 -W 2 gluetun-uk &>/dev/null; then
    echo -e "${GREEN}✓ Reachable${NC}"
else
    echo -e "${RED}✗ Unreachable${NC}"
fi

echo -n "Proxy Master → France VPN:  "
if docker exec proxy-master ping -c 1 -W 2 gluetun-fr &>/dev/null; then
    echo -e "${GREEN}✓ Reachable${NC}"
else
    echo -e "${RED}✗ Unreachable${NC}"
fi

echo -n "Proxy Master → CoreDNS:     "
if docker exec proxy-master ping -c 1 -W 2 coredns &>/dev/null; then
    echo -e "${GREEN}✓ Reachable${NC}"
else
    echo -e "${RED}✗ Unreachable${NC}"
fi

echo ""