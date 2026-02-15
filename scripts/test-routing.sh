#!/bin/bash
# =============================================================================
# VPN Gateway Routing Test Script
# =============================================================================
# Tests the routing configuration by checking if traffic is properly routed
# through the appropriate VPN endpoints.
# =============================================================================

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${BLUE}      🧪 VPN Gateway Routing Test Suite${NC}"
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

# =============================================================================
# Test 1: Check Routing Tables
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 1: Routing Tables${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if ip route show table uk_vpn | grep -q "default via 172.20.0.10"; then
    echo -e "  ${GREEN}✓${NC} UK VPN routing table configured"
else
    echo -e "  ${RED}✗${NC} UK VPN routing table missing"
fi

if ip route show table fr_vpn | grep -q "default via 172.20.0.11"; then
    echo -e "  ${GREEN}✓${NC} France VPN routing table configured"
else
    echo -e "  ${RED}✗${NC} France VPN routing table missing"
fi
echo ""

# =============================================================================
# Test 2: Check Policy Rules
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 2: Policy Routing Rules${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if ip rule show | grep -q "fwmark 0x1.*uk_vpn"; then
    echo -e "  ${GREEN}✓${NC} UK VPN policy rule exists (fwmark 0x1)"
else
    echo -e "  ${RED}✗${NC} UK VPN policy rule missing"
fi

if ip rule show | grep -q "fwmark 0x2.*fr_vpn"; then
    echo -e "  ${GREEN}✓${NC} France VPN policy rule exists (fwmark 0x2)"
else
    echo -e "  ${RED}✗${NC} France VPN policy rule missing"
fi
echo ""

# =============================================================================
# Test 3: Check IPSets
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 3: IPSet Configuration${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if ipset list uk_ips &>/dev/null; then
    uk_count=$(ipset list uk_ips | grep -c "^[0-9]" || echo "0")
    if [ "$uk_count" -gt 0 ]; then
        echo -e "  ${GREEN}✓${NC} UK IPSet exists with $uk_count entries"
    else
        echo -e "  ${YELLOW}⚠${NC} UK IPSet exists but is empty"
    fi
else
    echo -e "  ${RED}✗${NC} UK IPSet missing"
fi

if ipset list fr_ips &>/dev/null; then
    fr_count=$(ipset list fr_ips | grep -c "^[0-9]" || echo "0")
    if [ "$fr_count" -gt 0 ]; then
        echo -e "  ${GREEN}✓${NC} France IPSet exists with $fr_count entries"
    else
        echo -e "  ${YELLOW}⚠${NC} France IPSet exists but is empty"
    fi
else
    echo -e "  ${RED}✗${NC} France IPSet missing"
fi
echo ""

# =============================================================================
# Test 4: Check IPTables Rules
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 4: IPTables Rules${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if iptables -t mangle -L PREROUTING -n | grep -q "match-set uk_ips"; then
    echo -e "  ${GREEN}✓${NC} UK packet marking rule exists"
else
    echo -e "  ${RED}✗${NC} UK packet marking rule missing"
fi

if iptables -t mangle -L PREROUTING -n | grep -q "match-set fr_ips"; then
    echo -e "  ${GREEN}✓${NC} France packet marking rule exists"
else
    echo -e "  ${RED}✗${NC} France packet marking rule missing"
fi

if iptables -t nat -L POSTROUTING -n | grep -q "MASQUERADE"; then
    echo -e "  ${GREEN}✓${NC} NAT masquerading rules exist"
else
    echo -e "  ${RED}✗${NC} NAT masquerading rules missing"
fi
echo ""

# =============================================================================
# Test 5: Check VPN Connectivity
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 5: VPN Endpoint Connectivity${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if ping -c 1 -W 2 172.30.0.10 &>/dev/null; then
    echo -e "  ${GREEN}✓${NC} UK VPN endpoint (172.30.0.10) reachable"
else
    echo -e "  ${RED}✗${NC} UK VPN endpoint (172.30.0.10) unreachable"
fi

if ping -c 1 -W 2 172.30.0.11 &>/dev/null; then
    echo -e "  ${GREEN}✓${NC} France VPN endpoint (172.30.0.11) reachable"
else
    echo -e "  ${RED}✗${NC} France VPN endpoint (172.30.0.11) unreachable"
fi
echo ""

# =============================================================================
# Test 6: Check DNS Resolution
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 6: DNS Resolution${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if dig +short bbc.co.uk @172.30.0.2 +time=2 | grep -qE '^[0-9]+\.'; then
    echo -e "  ${GREEN}✓${NC} DNS resolution working (tested: bbc.co.uk)"
else
    echo -e "  ${RED}✗${NC} DNS resolution failed"
fi
echo ""

# =============================================================================
# Test 7: Sample Domain Routing Test
# =============================================================================
echo -e "${BOLD}${YELLOW}Test 7: Sample Domain Routing${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test BBC (should route through UK)
bbc_ip=$(dig +short bbc.co.uk @172.30.0.2 +time=2 | head -1)
if [ -n "$bbc_ip" ]; then
    if ipset test uk_ips "$bbc_ip" &>/dev/null; then
        echo -e "  ${GREEN}✓${NC} bbc.co.uk ($bbc_ip) is in UK IPSet"
    else
        echo -e "  ${YELLOW}⚠${NC} bbc.co.uk ($bbc_ip) NOT in UK IPSet (run dns-to-ipset.sh)"
    fi
else
    echo -e "  ${RED}✗${NC} Could not resolve bbc.co.uk"
fi

# Test France TV (should route through France)
ftv_ip=$(dig +short france.tv @172.30.0.2 +time=2 | head -1)
if [ -n "$ftv_ip" ]; then
    if ipset test fr_ips "$ftv_ip" &>/dev/null; then
        echo -e "  ${GREEN}✓${NC} france.tv ($ftv_ip) is in France IPSet"
    else
        echo -e "  ${YELLOW}⚠${NC} france.tv ($ftv_ip) NOT in France IPSet (run dns-to-ipset.sh)"
    fi
else
    echo -e "  ${RED}✗${NC} Could not resolve france.tv"
fi
echo ""

# =============================================================================
# Summary
# =============================================================================
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${BLUE}                    Test Summary${NC}"
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "If all tests pass, the routing is configured correctly."
echo "If IPSets are empty, run: /scripts/dns-to-ipset.sh"
echo ""
echo "To monitor traffic in real-time:"
echo "  watch -n 1 'iptables -t mangle -L -v -n'"
echo ""

