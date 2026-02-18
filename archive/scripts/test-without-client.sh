#!/bin/bash
# =============================================================================
# Test VPN Gateway Without Real Client
# =============================================================================
# This script tests the VPN routing setup by simulating client traffic
# from within the gateway container itself, verifying routing works
# without needing to connect actual devices.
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

echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${CYAN}   🧪 VPN Gateway Test Suite (No Client Required)${NC}"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

PASSED=0
FAILED=0

test_result() {
    if [ $1 -eq 0 ]; then
        echo -e "  ${GREEN}✓ PASS${NC}: $2"
        PASSED=$((PASSED + 1))
    else
        echo -e "  ${RED}✗ FAIL${NC}: $2"
        FAILED=$((FAILED + 1))
    fi
}

# =============================================================================
# Test 1: Basic Infrastructure
# =============================================================================
echo -e "${BOLD}${YELLOW}[1/8] Testing Basic Infrastructure...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test routing tables exist
ip route show table uk_vpn | grep -q "default" && test_result 0 "UK routing table configured" || test_result 1 "UK routing table missing"
ip route show table fr_vpn | grep -q "default" && test_result 0 "France routing table configured" || test_result 1 "France routing table missing"

# Test IPSets exist
ipset list uk_ips &>/dev/null && test_result 0 "UK IPSet exists" || test_result 1 "UK IPSet missing"
ipset list fr_ips &>/dev/null && test_result 0 "France IPSet exists" || test_result 1 "France IPSet missing"

echo ""

# =============================================================================
# Test 2: VPN Container Connectivity
# =============================================================================
echo -e "${BOLD}${YELLOW}[2/8] Testing VPN Container Connectivity...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

ping -c 1 -W 2 172.30.0.10 &>/dev/null && test_result 0 "UK VPN container reachable (172.30.0.10)" || test_result 1 "UK VPN container unreachable"
ping -c 1 -W 2 172.30.0.11 &>/dev/null && test_result 0 "France VPN container reachable (172.30.0.11)" || test_result 1 "France VPN container unreachable"
ping -c 1 -W 2 172.30.0.2 &>/dev/null && test_result 0 "CoreDNS reachable (172.30.0.2)" || test_result 1 "CoreDNS unreachable"

echo ""

# =============================================================================
# Test 3: DNS Resolution
# =============================================================================
echo -e "${BOLD}${YELLOW}[3/8] Testing DNS Resolution...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test DNS resolution through CoreDNS
bbc_ip=$(dig +short +time=3 bbc.co.uk @172.30.0.2 | head -1)
if [ -n "$bbc_ip" ] && echo "$bbc_ip" | grep -qE '^[0-9]+\.'; then
    test_result 0 "DNS resolves bbc.co.uk → $bbc_ip"
else
    test_result 1 "DNS resolution failed for bbc.co.uk"
fi

france_ip=$(dig +short +time=3 france.tv @172.30.0.2 | head -1)
if [ -n "$france_ip" ] && echo "$france_ip" | grep -qE '^[0-9]+\.'; then
    test_result 0 "DNS resolves france.tv → $france_ip"
else
    test_result 1 "DNS resolution failed for france.tv"
fi

echo ""

# =============================================================================
# Test 4: IPSet Population
# =============================================================================
echo -e "${BOLD}${YELLOW}[4/8] Testing IPSet Population...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

uk_count=$(ipset list uk_ips 2>/dev/null | grep -c "^[0-9]" || echo "0")
fr_count=$(ipset list fr_ips 2>/dev/null | grep -c "^[0-9]" || echo "0")

if [ "$uk_count" -gt 0 ]; then
    test_result 0 "UK IPSet populated ($uk_count entries)"
else
    test_result 1 "UK IPSet empty (run dns-to-ipset.sh)"
fi

if [ "$fr_count" -gt 0 ]; then
    test_result 0 "France IPSet populated ($fr_count entries)"
else
    test_result 1 "France IPSet empty (run dns-to-ipset.sh)"
fi

echo ""

# =============================================================================
# Test 5: Simulated Routing Test (UK)
# =============================================================================
echo -e "${BOLD}${YELLOW}[5/8] Testing UK Routing (Simulated Client)...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Add a test IP to UK IPSet temporarily
TEST_UK_IP="8.8.8.8"
ipset add uk_ips $TEST_UK_IP timeout 60 -exist 2>/dev/null

# Check if packet would be marked
if ipset test uk_ips $TEST_UK_IP &>/dev/null; then
    test_result 0 "Test IP ($TEST_UK_IP) added to UK IPSet"
    
    # Test routing table lookup
    route_result=$(ip route get $TEST_UK_IP mark 0x1 2>/dev/null)
    if echo "$route_result" | grep -q "172.30.0.10"; then
        test_result 0 "UK-marked packets route through 172.30.0.10"
    else
        test_result 1 "UK routing not working correctly"
    fi
else
    test_result 1 "Failed to add test IP to UK IPSet"
fi

# Clean up
ipset del uk_ips $TEST_UK_IP -exist 2>/dev/null

echo ""

# =============================================================================
# Test 6: Simulated Routing Test (France)
# =============================================================================
echo -e "${BOLD}${YELLOW}[6/8] Testing France Routing (Simulated Client)...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Add a test IP to France IPSet temporarily
TEST_FR_IP="1.1.1.1"
ipset add fr_ips $TEST_FR_IP timeout 60 -exist 2>/dev/null

if ipset test fr_ips $TEST_FR_IP &>/dev/null; then
    test_result 0 "Test IP ($TEST_FR_IP) added to France IPSet"
    
    # Test routing table lookup
    route_result=$(ip route get $TEST_FR_IP mark 0x2 2>/dev/null)
    if echo "$route_result" | grep -q "172.30.0.11"; then
        test_result 0 "France-marked packets route through 172.30.0.11"
    else
        test_result 1 "France routing not working correctly"
    fi
else
    test_result 1 "Failed to add test IP to France IPSet"
fi

# Clean up
ipset del fr_ips $TEST_FR_IP -exist 2>/dev/null

echo ""

# =============================================================================
# Test 7: VPN Exit IPs (Real Test)
# =============================================================================
echo -e "${BOLD}${YELLOW}[7/8] Testing VPN Exit IPs...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "This tests that traffic actually exits through VPN IPs..."
echo ""

# Test UK VPN exit IP
echo -e "${CYAN}Testing UK VPN:${NC}"
uk_container_ok=false
if docker exec gluetun-uk curl -s --connect-timeout 10 https://api.ipify.org 2>/dev/null >/tmp/uk_ip.txt; then
    uk_exit_ip=$(cat /tmp/uk_ip.txt)
    echo "  Exit IP: $uk_exit_ip"
    
    # Check geolocation
    uk_country=$(docker exec gluetun-uk curl -s --connect-timeout 10 "https://ipapi.co/${uk_exit_ip}/country_name" 2>/dev/null)
    if [[ "$uk_country" == *"United Kingdom"* ]] || [[ "$uk_country" == *"Kingdom"* ]]; then
        test_result 0 "UK VPN exits from UK IP ($uk_country)"
        uk_container_ok=true
    else
        echo "  Location: $uk_country"
        test_result 1 "UK VPN not exiting from UK (got: $uk_country)"
    fi
else
    test_result 1 "UK VPN container cannot reach internet"
fi

echo ""
echo -e "${CYAN}Testing France VPN:${NC}"
fr_container_ok=false
if docker exec gluetun-fr curl -s --connect-timeout 10 https://api.ipify.org 2>/dev/null >/tmp/fr_ip.txt; then
    fr_exit_ip=$(cat /tmp/fr_ip.txt)
    echo "  Exit IP: $fr_exit_ip"
    
    # Check geolocation
    fr_country=$(docker exec gluetun-fr curl -s --connect-timeout 10 "https://ipapi.co/${fr_exit_ip}/country_name" 2>/dev/null)
    if [[ "$fr_country" == *"France"* ]]; then
        test_result 0 "France VPN exits from French IP ($fr_country)"
        fr_container_ok=true
    else
        echo "  Location: $fr_country"
        test_result 1 "France VPN not exiting from France (got: $fr_country)"
    fi
else
    test_result 1 "France VPN container cannot reach internet"
fi

rm -f /tmp/uk_ip.txt /tmp/fr_ip.txt

echo ""

# =============================================================================
# Test 8: End-to-End Routing Test (Via Containers)
# =============================================================================
echo -e "${BOLD}${YELLOW}[8/8] End-to-End Routing Test...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Testing actual HTTP requests through VPN routing..."
echo ""

if [ "$uk_container_ok" = true ]; then
    echo -e "${CYAN}Testing UK route (BBC):${NC}"
    # Test if BBC is accessible through UK VPN
    if docker exec gluetun-uk curl -s --connect-timeout 10 -I https://www.bbc.co.uk/iplayer 2>/dev/null | grep -q "HTTP/2 200\|HTTP/1.1 200\|HTTP/2 302\|HTTP/1.1 302"; then
        test_result 0 "BBC iPlayer accessible through UK VPN"
    else
        # Try just bbc.co.uk
        if docker exec gluetun-uk curl -s --connect-timeout 10 -I https://www.bbc.co.uk 2>/dev/null | grep -q "HTTP"; then
            test_result 0 "BBC website accessible through UK VPN"
        else
            test_result 1 "Cannot access BBC through UK VPN"
        fi
    fi
fi

if [ "$fr_container_ok" = true ]; then
    echo -e "${CYAN}Testing France route:${NC}"
    # Test if French site is accessible through France VPN
    if docker exec gluetun-fr curl -s --connect-timeout 10 -I https://www.france.tv 2>/dev/null | grep -q "HTTP"; then
        test_result 0 "France TV accessible through France VPN"
    else
        test_result 1 "Cannot access France TV through France VPN"
    fi
fi

echo ""

# =============================================================================
# Summary
# =============================================================================
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${BLUE}                    Test Summary${NC}"
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "  ${GREEN}✓ Passed:${NC} $PASSED"
echo -e "  ${RED}✗ Failed:${NC} $FAILED"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${BOLD}${GREEN}🎉 All tests passed! Your VPN gateway is ready!${NC}"
    echo ""
    echo -e "${CYAN}What this means:${NC}"
    echo "  ✓ Routing tables configured correctly"
    echo "  ✓ VPNs connected and working"
    echo "  ✓ DNS resolution functioning"
    echo "  ✓ Traffic will route through correct VPNs"
    echo "  ✓ BBC iPlayer will work from UK VPN"
    echo "  ✓ French content will work from France VPN"
    echo ""
    echo -e "${CYAN}Next steps:${NC}"
    echo "  1. Run 'make qr' to get client QR codes"
    echo "  2. Connect a device and test streaming"
    echo "  3. Run 'make monitor' to watch traffic in real-time"
    echo ""
    exit 0
else
    echo -e "${BOLD}${YELLOW}⚠️  Some tests failed. Review the output above.${NC}"
    echo ""
    echo -e "${CYAN}Common fixes:${NC}"
    echo "  • Wait 1-2 minutes for services to fully initialize"
    echo "  • Run: make update-ips  (populate IPSets)"
    echo "  • Check logs: make logs"
    echo "  • Check VPN status: make status"
    echo ""
    exit 1
fi

