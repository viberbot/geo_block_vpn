#!/bin/bash
# Test client to verify VPN routing

echo "🧪 VPN Test Client"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Test 1: What's my IP?
echo ""
echo "Test 1: Direct IP check"
MY_IP=$(curl -s --max-time 5 http://ifconfig.me)
echo "My IP: $MY_IP"

# Test 2: Can I reach BBC?
echo ""
echo "Test 2: BBC access (should route through UK VPN)"
BBC_RESPONSE=$(curl -s --max-time 10 https://www.bbc.co.uk/iplayer 2>&1 | head -20)
if echo "$BBC_RESPONSE" | grep -qi "not available"; then
    echo "❌ FAILED: BBC iPlayer blocked"
else
    echo "✅ SUCCESS: BBC iPlayer accessible"
fi

# Test 3: Can I reach France.tv?
echo ""
echo "Test 3: France.tv access (should route through FR VPN)"
FRANCE_RESPONSE=$(curl -s --max-time 10 https://www.france.tv 2>&1 | head -20)
if echo "$FRANCE_RESPONSE" | grep -qi "not available\|indisponible"; then
    echo "❌ FAILED: France.tv blocked"
else
    echo "✅ SUCCESS: France.tv accessible"
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

