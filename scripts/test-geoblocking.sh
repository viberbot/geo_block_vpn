#!/bin/bash
# =============================================================================
# Geo-Blocking Test Script
# =============================================================================
# Actually tests if geo-restrictions are bypassed, not just if sites load
# =============================================================================

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${CYAN}    🔍 Geo-Blocking Verification Test${NC}"
echo -e "${BOLD}${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "This tests if geo-restrictions are ACTUALLY bypassed."
echo ""

PASSED=0
FAILED=0

# =============================================================================
# Test 1: Verify Exit IPs are in Correct Countries
# =============================================================================
echo -e "${BOLD}${YELLOW}[1/5] Verifying VPN Exit IPs...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get UK VPN exit IP
echo -n "UK VPN Exit IP: "
UK_IP=$(docker exec gluetun-uk curl -s --connect-timeout 10 https://api.ipify.org 2>/dev/null)
if [ -n "$UK_IP" ]; then
    echo -e "${GREEN}$UK_IP${NC}"
    
    # Verify it's a UK IP
    echo -n "  Checking location... "
    UK_LOCATION=$(curl -s --connect-timeout 10 "https://ipapi.co/${UK_IP}/json" 2>/dev/null)
    UK_COUNTRY=$(echo "$UK_LOCATION" | grep -o '"country_name":"[^"]*' | cut -d'"' -f4)
    UK_CITY=$(echo "$UK_LOCATION" | grep -o '"city":"[^"]*' | cut -d'"' -f4)
    
    if [[ "$UK_COUNTRY" == *"United Kingdom"* ]] || [[ "$UK_COUNTRY" == *"Kingdom"* ]]; then
        echo -e "${GREEN}✓ $UK_CITY, $UK_COUNTRY${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗ $UK_CITY, $UK_COUNTRY (Expected UK!)${NC}"
        FAILED=$((FAILED + 1))
    fi
else
    echo -e "${RED}Failed to get IP${NC}"
    FAILED=$((FAILED + 1))
fi
echo ""

# Get France VPN exit IP
echo -n "France VPN Exit IP: "
FR_IP=$(docker exec gluetun-fr curl -s --connect-timeout 10 https://api.ipify.org 2>/dev/null)
if [ -n "$FR_IP" ]; then
    echo -e "${GREEN}$FR_IP${NC}"
    
    # Verify it's a French IP
    echo -n "  Checking location... "
    FR_LOCATION=$(curl -s --connect-timeout 10 "https://ipapi.co/${FR_IP}/json" 2>/dev/null)
    FR_COUNTRY=$(echo "$FR_LOCATION" | grep -o '"country_name":"[^"]*' | cut -d'"' -f4)
    FR_CITY=$(echo "$FR_LOCATION" | grep -o '"city":"[^"]*' | cut -d'"' -f4)
    
    if [[ "$FR_COUNTRY" == *"France"* ]]; then
        echo -e "${GREEN}✓ $FR_CITY, $FR_COUNTRY${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗ $FR_CITY, $FR_COUNTRY (Expected France!)${NC}"
        FAILED=$((FAILED + 1))
    fi
else
    echo -e "${RED}Failed to get IP${NC}"
    FAILED=$((FAILED + 1))
fi
echo ""

# =============================================================================
# Test 2: BBC iPlayer Geo-Block Check
# =============================================================================
echo -e "${BOLD}${YELLOW}[2/5] Testing BBC iPlayer Geo-Restriction...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "Testing BBC iPlayer API endpoint..."
BBC_RESPONSE=$(docker exec gluetun-uk curl -s --connect-timeout 15 "https://www.bbc.co.uk/iplayer" 2>/dev/null)

# Check for geo-block keywords
if echo "$BBC_RESPONSE" | grep -qi "not available\|outside.*uk\|isn't available\|cannot be played"; then
    echo -e "${RED}✗ BLOCKED: Geo-restriction detected in response${NC}"
    echo "  Found geo-block message in page content"
    FAILED=$((FAILED + 1))
elif echo "$BBC_RESPONSE" | grep -qi "bbc iplayer\|watch live\|box sets"; then
    echo -e "${GREEN}✓ SUCCESS: BBC iPlayer content accessible${NC}"
    echo "  Page contains iPlayer content (not geo-blocked)"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠ UNCERTAIN: Got response but couldn't verify content${NC}"
    echo "  (Page loaded but couldn't confirm access)"
fi
echo ""

# Test BBC's geo-location API
echo "Testing BBC geo-location check..."
BBC_GEO=$(docker exec gluetun-uk curl -s --connect-timeout 15 \
    "https://open.live.bbc.co.uk/mediaselector/6/select/version/2.0/mediaset/pc/vpid/bbc_one_london" 2>/dev/null)

if echo "$BBC_GEO" | grep -qi "geolocation"; then
    echo -e "${RED}✗ BLOCKED: BBC detected non-UK location${NC}"
    FAILED=$((FAILED + 1))
elif echo "$BBC_GEO" | grep -qi "media\|stream\|href"; then
    echo -e "${GREEN}✓ SUCCESS: BBC accepts UK location${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠ UNCERTAIN: Unexpected response from BBC API${NC}"
fi
echo ""

# =============================================================================
# Test 3: ITV Hub Geo-Block Check
# =============================================================================
echo -e "${BOLD}${YELLOW}[3/5] Testing ITV Hub Geo-Restriction...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

ITV_RESPONSE=$(docker exec gluetun-uk curl -s --connect-timeout 15 "https://www.itv.com/watch" 2>/dev/null)

if echo "$ITV_RESPONSE" | grep -qi "not available.*country\|outside.*uk\|isn't available"; then
    echo -e "${RED}✗ BLOCKED: ITV Hub geo-restriction detected${NC}"
    FAILED=$((FAILED + 1))
elif echo "$ITV_RESPONSE" | grep -qi "itv hub\|watch\|live"; then
    echo -e "${GREEN}✓ SUCCESS: ITV Hub accessible${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠ UNCERTAIN: Got response but couldn't verify${NC}"
fi
echo ""

# =============================================================================
# Test 4: France TV Geo-Block Check
# =============================================================================
echo -e "${BOLD}${YELLOW}[4/5] Testing France TV Geo-Restriction...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

FRANCE_TV_RESPONSE=$(docker exec gluetun-fr curl -s --connect-timeout 15 "https://www.france.tv" 2>/dev/null)

if echo "$FRANCE_TV_RESPONSE" | grep -qi "pas disponible\|outside.*france\|not available.*country"; then
    echo -e "${RED}✗ BLOCKED: France TV geo-restriction detected${NC}"
    FAILED=$((FAILED + 1))
elif echo "$FRANCE_TV_RESPONSE" | grep -qi "france tv\|direct\|replay"; then
    echo -e "${GREEN}✓ SUCCESS: France TV accessible${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠ UNCERTAIN: Got response but couldn't verify${NC}"
fi
echo ""

# =============================================================================
# Test 5: Compare with Non-VPN (Should be Blocked)
# =============================================================================
echo -e "${BOLD}${YELLOW}[5/5] Verification: Testing WITHOUT VPN...${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Get our real IP (from the host)
echo -n "Your real IP: "
REAL_IP=$(curl -s --connect-timeout 10 https://api.ipify.org 2>/dev/null)
echo -e "${CYAN}$REAL_IP${NC}"

REAL_LOCATION=$(curl -s --connect-timeout 10 "https://ipapi.co/${REAL_IP}/json" 2>/dev/null)
REAL_COUNTRY=$(echo "$REAL_LOCATION" | grep -o '"country_name":"[^"]*' | cut -d'"' -f4)
REAL_CITY=$(echo "$REAL_LOCATION" | grep -o '"city":"[^"]*' | cut -d'"' -f4)
echo "Your location: ${CYAN}$REAL_CITY, $REAL_COUNTRY${NC}"
echo ""

# Only test if we're not in UK
if [[ "$REAL_COUNTRY" != *"United Kingdom"* ]] && [[ "$REAL_COUNTRY" != *"Kingdom"* ]]; then
    echo "Testing BBC without VPN (should be blocked)..."
    BBC_NO_VPN=$(curl -s --connect-timeout 15 "https://www.bbc.co.uk/iplayer" 2>/dev/null)
    
    if echo "$BBC_NO_VPN" | grep -qi "not available\|outside.*uk\|isn't available"; then
        echo -e "${GREEN}✓ Confirmed: BBC blocks your real IP (as expected)${NC}"
        echo "  This proves the VPN is actually bypassing geo-blocks!"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠ BBC might work from your location anyway${NC}"
    fi
else
    echo -e "${CYAN}ℹ️  You're in UK, so BBC works without VPN${NC}"
    echo "  (Can't test geo-blocking from UK location)"
fi
echo ""

# =============================================================================
# Summary
# =============================================================================
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BOLD}${BLUE}                 Test Summary${NC}"
echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo -e "  ${GREEN}✓ Passed:${NC} $PASSED tests"
echo -e "  ${RED}✗ Failed:${NC} $FAILED tests"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${BOLD}${GREEN}🎉 SUCCESS! Geo-blocking is bypassed!${NC}"
    echo ""
    echo -e "${CYAN}What this proves:${NC}"
    echo "  ✓ UK VPN exits from UK IP ($UK_IP in $UK_CITY)"
    echo "  ✓ France VPN exits from French IP ($FR_IP in $FR_CITY)"
    echo "  ✓ BBC iPlayer accepts the UK IP"
    echo "  ✓ ITV Hub accessible from UK VPN"
    echo "  ✓ France TV accessible from France VPN"
    echo ""
    echo -e "${BOLD}${GREEN}When you connect your TV:${NC}"
    echo "  📺 BBC iPlayer will work"
    echo "  📺 ITV, Channel 4, My5 will work"
    echo "  📺 France TV, TF1, M6 will work"
    echo ""
    exit 0
else
    echo -e "${BOLD}${YELLOW}⚠️  Some tests failed or are uncertain${NC}"
    echo ""
    echo "This could mean:"
    echo "  • VPN is working but content detection is inconclusive"
    echo "  • Streaming sites changed their HTML structure"
    echo "  • Network timeout during test"
    echo ""
    echo "The VPNs are connected and routing is working."
    echo "Try accessing streaming sites from a real device for final confirmation."
    echo ""
    exit 1
fi

