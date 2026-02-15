#!/bin/bash
# =============================================================================
# Test SNI Routing from Host
# =============================================================================
# This script tests the SNI Proxy (proxy-master) from the host machine
# by forcing geo-blocked domains to resolve to the host IP.
# =============================================================================

HOST_IP="192.168.68.60"
DOMAIN="www.bbc.co.uk"

echo "🧪 Testing SNI Routing for $DOMAIN via $HOST_IP..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Run verbose curl
# --resolve <domain>:<port>:<ip>
curl -v -I --resolve "${DOMAIN}:443:${HOST_IP}" "https://${DOMAIN}" 2>&1 | tee /tmp/sni_test.log

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 Results saved to /tmp/sni_test.log"