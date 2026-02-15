#!/bin/bash
# =============================================================================
# VPN Gateway Routing Setup Script
# =============================================================================
# This script configures policy-based routing for the WireGuard gateway
# to route traffic through region-specific VPN endpoints.
#
# Must be run with NET_ADMIN capability inside the WireGuard container
# =============================================================================

set -e

echo "🚀 Starting VPN Gateway Routing Configuration..."

# =============================================================================
# Configuration Variables
# =============================================================================
UK_VPN_IP="172.30.0.10"
FR_VPN_IP="172.30.0.11"
VPN_SUBNET="10.13.13.0/24"
DOCKER_NET="172.30.0.0/16"

# Detect interface for Docker network based on IP
INTERFACE=$(ip -o -4 addr show | awk '$4 == "172.30.0.20/16" {print $2}')
if [ -z "$INTERFACE" ]; then
    echo "⚠️  Warning: Could not detect interface for IP 172.30.0.20, falling back to eth0"
    INTERFACE="eth0"
fi
echo "🌐 Using interface $INTERFACE for $DOCKER_NET"

UK_TABLE_ID=100
FR_TABLE_ID=101

UK_FWMARK=0x1
FR_FWMARK=0x2

# =============================================================================
# 1. Setup Routing Tables
# =============================================================================
echo "📋 Setting up routing tables..."

# Add custom routing tables if not already present
if ! grep -q "uk_vpn" /etc/iproute2/rt_tables 2>/dev/null; then
    echo "$UK_TABLE_ID uk_vpn" >> /etc/iproute2/rt_tables
    echo "  ✓ Added uk_vpn routing table (ID: $UK_TABLE_ID)"
fi

if ! grep -q "fr_vpn" /etc/iproute2/rt_tables 2>/dev/null; then
    echo "$FR_TABLE_ID fr_vpn" >> /etc/iproute2/rt_tables
    echo "  ✓ Added fr_vpn routing table (ID: $FR_TABLE_ID)"
fi

# =============================================================================
# 2. Configure Routes in Custom Tables
# =============================================================================
echo "🛣️  Configuring routes..."

# Clear existing routes
ip route flush table uk_vpn 2>/dev/null || true
ip route flush table fr_vpn 2>/dev/null || true

# UK VPN route - all traffic goes through UK NordVPN container
ip route add default via $UK_VPN_IP dev $INTERFACE table uk_vpn
echo "  ✓ UK route: default via $UK_VPN_IP"

# France VPN route - all traffic goes through FR NordVPN container
ip route add default via $FR_VPN_IP dev $INTERFACE table fr_vpn
echo "  ✓ FR route: default via $FR_VPN_IP"

# =============================================================================
# 3. Setup Policy Routing Rules
# =============================================================================
echo "⚖️  Setting up policy routing rules..."

# Clear existing rules for our marks
ip rule del fwmark $UK_FWMARK 2>/dev/null || true
ip rule del fwmark $FR_FWMARK 2>/dev/null || true

# Add policy routing rules
# Packets marked with UK mark use uk_vpn table
ip rule add fwmark $UK_FWMARK table uk_vpn priority 100
echo "  ✓ Policy rule: fwmark $UK_FWMARK → uk_vpn table"

# Packets marked with FR mark use fr_vpn table
ip rule add fwmark $FR_FWMARK table fr_vpn priority 101
echo "  ✓ Policy rule: fwmark $FR_FWMARK → fr_vpn table"

# =============================================================================
# 4. Create IPSets for Domain-based Routing
# =============================================================================
echo "📦 Creating IPSets..."

# Create UK IPSet (hash:ip with timeout)
ipset create uk_ips hash:ip timeout 86400 maxelem 10000 -exist
echo "  ✓ Created uk_ips IPSet (timeout: 24h, max: 10k entries)"

# Create France IPSet
ipset create fr_ips hash:ip timeout 86400 maxelem 10000 -exist
echo "  ✓ Created fr_ips IPSet (timeout: 24h, max: 10k entries)"

# =============================================================================
# 5. Setup IPTables Rules
# =============================================================================
echo "🔥 Configuring IPTables..."

# Flush existing rules in our custom chains
iptables -t mangle -F 2>/dev/null || true
iptables -t nat -F POSTROUTING 2>/dev/null || true

# --- MANGLE TABLE: Packet Marking ---
echo "  📍 Mangle table: Marking packets..."

# PREROUTING: Mark packets from VPN clients
# Mark packets destined for UK IPs
iptables -t mangle -A PREROUTING \
    -m set --match-set uk_ips dst \
    -j MARK --set-mark $UK_FWMARK
echo "    ✓ PREROUTING: UK-bound packets → mark $UK_FWMARK"

# Mark packets destined for France IPs
iptables -t mangle -A PREROUTING \
    -m set --match-set fr_ips dst \
    -j MARK --set-mark $FR_FWMARK
echo "    ✓ PREROUTING: FR-bound packets → mark $FR_FWMARK"

# OUTPUT: Mark packets from the gateway itself (proxies)
# This is crucial for SNIproxy and Tinyproxy traffic
iptables -t mangle -A OUTPUT \
    -m set --match-set uk_ips dst \
    -j MARK --set-mark $UK_FWMARK
echo "    ✓ OUTPUT: UK-bound packets → mark $UK_FWMARK"

iptables -t mangle -A OUTPUT \
    -m set --match-set fr_ips dst \
    -j MARK --set-mark $FR_FWMARK
echo "    ✓ OUTPUT: FR-bound packets → mark $FR_FWMARK"

# --- NAT TABLE: Masquerading ---
echo "  🎭 NAT table: Masquerading..."

# Masquerade traffic going to UK VPN (for gateway's own traffic)
iptables -t nat -A POSTROUTING \
    -o $INTERFACE \
    -d $UK_VPN_IP \
    -j MASQUERADE
echo "    ✓ Traffic to UK VPN → MASQUERADE"

# Masquerade traffic going to FR VPN (for gateway's own traffic)
iptables -t nat -A POSTROUTING \
    -o $INTERFACE \
    -d $FR_VPN_IP \
    -j MASQUERADE
echo "    ✓ Traffic to FR VPN → MASQUERADE"

# Mark-based masquerading for VPN clients
# UK-bound traffic (marked with 0x1)
iptables -t nat -A POSTROUTING \
    -s $VPN_SUBNET \
    -o $INTERFACE \
    -m mark --mark $UK_FWMARK \
    -j MASQUERADE
echo "    ✓ UK-marked traffic → MASQUERADE"

# France-bound traffic (marked with 0x2)
iptables -t nat -A POSTROUTING \
    -s $VPN_SUBNET \
    -o $INTERFACE \
    -m mark --mark $FR_FWMARK \
    -j MASQUERADE
echo "    ✓ FR-marked traffic → MASQUERADE"

# Unmarked traffic (general internet) - goes direct
iptables -t nat -A POSTROUTING \
    -s $VPN_SUBNET \
    -o $INTERFACE \
    -j MASQUERADE
echo "    ✓ Unmarked traffic → MASQUERADE (direct)"

# --- FILTER TABLE: Forwarding Rules ---
echo "  ↔️  Filter table: Forwarding rules..."

# Allow forwarding from WireGuard to Docker network
iptables -A FORWARD -i wg0 -o $INTERFACE -j ACCEPT
echo "    ✓ Allow: wg0 → eth0"

# Allow established/related connections back
iptables -A FORWARD \
    -i $INTERFACE -o wg0 \
    -m state --state RELATED,ESTABLISHED \
    -j ACCEPT
echo "    ✓ Allow: eth0 → wg0 (ESTABLISHED)"

# Allow forwarding within Docker network
iptables -A FORWARD -s $DOCKER_NET -d $DOCKER_NET -j ACCEPT
echo "    ✓ Allow: Docker network internal"

# =============================================================================
# 6. (Optional) Enable IP Forwarding (handled by docker-compose)
# =============================================================================
# echo "🔀 Enabling IP forwarding..."
# sysctl -w net.ipv4.ip_forward=1 > /dev/null
# sysctl -w net.ipv4.conf.all.src_valid_mark=1 > /dev/null
# echo "  ✓ IP forwarding enabled"

# =============================================================================
# 7. Verification
# =============================================================================
echo ""
echo "✅ Routing configuration complete!"
echo ""
echo "📊 Current Configuration:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Routing Tables:"
ip route show table uk_vpn | sed 's/^/  UK:  /'
ip route show table fr_vpn | sed 's/^/  FR:  /'
echo ""
echo "Policy Rules:"
ip rule show | grep -E "(uk_vpn|fr_vpn|100|101)" | sed 's/^/  /'
echo ""
echo "IPSets:"
echo "  uk_ips: $(ipset list uk_ips | grep -c "^[0-9]" || echo "0") entries"
echo "  fr_ips: $(ipset list fr_ips | grep -c "^[0-9]" || echo "0") entries"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "🎯 Next steps:"
echo "  1. Run dns-to-ipset.sh to populate IP sets"
echo "  2. Test connectivity from a VPN client"
echo "  3. Monitor with: watch -n 1 'iptables -t mangle -L -v -n'"

