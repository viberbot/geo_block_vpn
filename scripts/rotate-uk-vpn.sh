#!/bin/bash
# =============================================================================
# BBC iPlayer VPN Rotation Script (V7 - PLAYWRIGHT VERIFIED)
# =============================================================================

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'
BOLD='\033[1m'

echo -e "${BOLD}🎬 Starting Deep-Verified BBC iPlayer Search...${NC}"

while true; do
    echo -e "🚀 Restarting UK VPN stack..."
    docker restart gluetun-uk proxy-uk > /dev/null
    
    echo -n "⏳ Waiting 60s for tunnel to settle... "
    sleep 60
    
    TUNNEL_IP=$(docker exec gluetun-uk wget -qO- https://api.ipify.org 2>/dev/null || echo "OFFLINE")
    if [ "$TUNNEL_IP" == "OFFLINE" ]; then
        echo -e "${RED}❌ TUNNEL OFFLINE.${NC} Retrying..."
        continue
    fi
    echo -e "Current IP: ${YELLOW}$TUNNEL_IP${NC}"

    # Perform the "Honest" Playwright check
    echo "🔍 Running browser-level diagnostic..."
    node scripts/check-iplayer.js | grep "GEO-BLOCKED" > /dev/null
    
    if [ $? -eq 0 ]; then
        echo -e "${RED}❌ STILL BLOCKED.${NC} Rotating to next server..."
        sleep 5
    else
        echo -e "${GREEN}✅ SUCCESS!${NC} Browser is unblocked on IP: $TUNNEL_IP"
        break
    fi
done

echo -e "\n${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}    🎉 iPlayer is active! Enjoy your show.${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"