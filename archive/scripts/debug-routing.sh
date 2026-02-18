#!/bin/bash
# Quick debug script to check why routing isn't working

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔍 Routing Debug Report"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "1. Connected Clients:"
wg show wg0 peers 2>/dev/null | wc -l
echo ""

echo "2. UK IPSet entries:"
ipset list uk_ips 2>/dev/null | grep "Number of entries"
echo ""

echo "3. Mangle table (packet marking):"
iptables -t mangle -L PREROUTING -n 2>/dev/null | grep -c "match-set"
echo ""

echo "4. Routing tables:"
ip route show table uk_vpn 2>/dev/null | head -1
ip route show table fr_vpn 2>/dev/null | head -1
echo ""

echo "5. Policy rules:"
ip rule show | grep -E "uk_vpn|fr_vpn" | wc -l
echo ""

echo "6. Test: Would BBC route correctly?"
BBC_IP="151.101.0.81"
if ipset test uk_ips $BBC_IP 2>/dev/null; then
    echo "✓ BBC IP ($BBC_IP) is in uk_ips"
    ROUTE=$(ip route get $BBC_IP mark 0x1 2>/dev/null)
    if echo "$ROUTE" | grep -q "172.30.0.10"; then
        echo "✓ Would route through UK VPN"
    else
        echo "✗ Would NOT route through UK VPN"
        echo "   Route: $ROUTE"
    fi
else
    echo "✗ BBC IP not in uk_ips"
fi
echo ""

echo "7. NAT rules:"
iptables -t nat -L POSTROUTING -n 2>/dev/null | grep -c MASQUERADE
echo ""

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Likely Issue:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "The mangle rules might not be matching packets from wg0"
echo "OR the VPN containers aren't routing properly"
echo ""
echo "Try: iptables -t mangle -L -v -n | grep uk_ips"
echo ""

