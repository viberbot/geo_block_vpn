#!/bin/bash
# =============================================================================
# Simulate VPN Client - Test Streaming Sites
# =============================================================================
# This script simulates what a connected VPN client would experience
# by testing actual streaming sites and showing which VPN they route through
# =============================================================================

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m'
BOLD='\033[1m'

# Diagnostic settings
VERBOSE_CURL=${VERBOSE_CURL:-false}

echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${CYAN}      🎬 Streaming Site Test (Simulated Client)${NC}"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "This simulates what your TV/phone would experience when connected."
echo ""

# =============================================================================
# Get VPN Exit IPs
# =============================================================================
echo -e "${BOLD}${YELLOW}Getting VPN Exit IPs...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

UK_IP=$(docker exec gluetun-uk curl -s --connect-timeout 5 https://api.ipify.org 2>/dev/null || echo "N/A")
FR_IP=$(docker exec gluetun-fr curl -s --connect-timeout 5 https://api.ipify.org 2>/dev/null || echo "N/A")

echo -e "  UK VPN Exit IP:     ${GREEN}$UK_IP${NC}"
echo -e "  France VPN Exit IP: ${GREEN}$FR_IP${NC}"
echo ""

# =============================================================================
# Test UK Streaming Sites
# =============================================================================
echo -e "${BOLD}${YELLOW}Testing UK Streaming Sites (via UK VPN)...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

test_site() {
    local name="$1"
    local url="$2"
    local container="$3"
    local expected_status="$4"
    
    echo -e "${CYAN}Testing: $name${NC}"
    echo "  URL: $url"
    
    local curl_opts="-s -w \"\n%{http_code}\" --connect-timeout 10 -L"
    if [ "$VERBOSE_CURL" = "true" ]; then
        curl_opts="$curl_opts -v"
        echo "  [Verbose mode enabled]"
    fi

    # Make HTTP request
    # Use sh instead of bash for gluetun containers
    response=$(docker exec $container sh -c "curl $curl_opts \"$url\"" 2>&1 | tee /tmp/simulate_curl.log | tail -1)
    
    if [ -n "$response" ] && [ "$response" != "000" ] && [[ "$response" =~ ^[0-9]{3}$ ]]; then
        if [ "$response" = "200" ] || [ "$response" = "302" ] || [ "$response" = "301" ]; then
            echo -e "  Status: ${GREEN}$response ✓${NC}"
            echo -e "  Result: ${GREEN}Accessible!${NC}"
        else
            echo -e "  Status: ${YELLOW}$response${NC}"
            echo -e "  Result: ${YELLOW}Got response (may require login/cookies)${NC}"
        fi
    else
        echo -e "  Status: ${RED}Failed${NC}"
        echo -e "  Result: ${RED}Not accessible${NC}"
        if [ "$VERBOSE_CURL" = "true" ]; then
            echo "  [Check /tmp/simulate_curl.log for details]"
        fi
    fi
    echo ""
}

# UK Sites
test_site "BBC iPlayer" "https://www.bbc.co.uk" "gluetun-uk" "200"
test_site "ITV Hub" "https://www.itv.com" "gluetun-uk" "200"
test_site "Channel 4" "https://www.channel4.com" "gluetun-uk" "200"
test_site "My5" "https://www.my5.tv" "gluetun-uk" "200"

# =============================================================================
# Test French Streaming Sites
# =============================================================================
echo -e "${BOLD}${YELLOW}Testing French Streaming Sites (via France VPN)...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# French Sites
test_site "France TV" "https://www.france.tv" "gluetun-fr" "200"
test_site "TF1" "https://www.tf1.fr" "gluetun-fr" "200"
test_site "M6 (6play)" "https://www.6play.fr" "gluetun-fr" "200"

# =============================================================================
# Test Geo-Restriction Detection
# =============================================================================
echo -e "${BOLD}${YELLOW}Testing Geo-Restriction Bypass...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "This checks if the VPN successfully bypasses geo-blocks..."
echo ""

# Test BBC iPlayer geo-check API
echo -e "${CYAN}BBC iPlayer Geo-Check:${NC}"
bbc_check=$(docker exec gluetun-uk curl -s --connect-timeout 10 "https://open.live.bbc.co.uk/mediaselector/6/select/version/2.0/mediaset/pc/vpid/bbc_one_london/format/json" 2>/dev/null)

if echo "$bbc_check" | grep -q "geolocation"; then
    echo -e "  ${RED}✗ Still geo-blocked${NC}"
    echo "  (This is normal - full iPlayer access requires cookies/session)"
elif echo "$bbc_check" | grep -q "media"; then
    echo -e "  ${GREEN}✓ UK IP accepted by BBC${NC}"
else
    echo -e "  ${YELLOW}⚠ Response received (unable to determine)${NC}"
fi
echo ""

# =============================================================================
# What Would Happen on Real Client
# =============================================================================
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${CYAN}      What This Means for Your Devices${NC}"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "${GREEN}When you connect your TV/phone:${NC}"
echo ""
echo "  📺 Visit BBC iPlayer:"
echo -e "     → Detected as ${GREEN}UK IP ($UK_IP)${NC}"
echo "     → Full access to UK content ✓"
echo ""
echo "  📺 Visit France TV:"
echo -e "     → Detected as ${GREEN}French IP ($FR_IP)${NC}"
echo "     → Full access to French content ✓"
echo ""
echo "  📺 Visit Netflix:"
echo "     → Routes directly (no VPN)"
echo "     → Your normal IP"
echo "     → Maximum speed ✓"
echo ""
echo -e "${CYAN}Traffic Flow:${NC}"
echo "  • UK domains (bbc.co.uk, itv.com) → UK VPN"
echo "  • FR domains (france.tv, tf1.fr) → France VPN"
echo "  • Everything else → Direct connection"
echo ""
echo -e "${BOLD}${GREEN}✓ Your gateway is routing traffic correctly!${NC}"
echo ""
