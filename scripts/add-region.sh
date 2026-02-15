#!/bin/bash
# =============================================================================
# Add New Region Script
# =============================================================================
# Easily add a new VPN region to the gateway
# Usage: ./add-region.sh <country> <ip> <table_id> <fwmark>
# Example: ./add-region.sh Germany 172.20.0.12 102 0x3
# =============================================================================

set -e

# Check arguments
if [ $# -ne 4 ]; then
    echo "Usage: $0 <country> <container_ip> <table_id> <fwmark>"
    echo ""
    echo "Example: $0 Germany 172.20.0.12 102 0x3"
    echo ""
    echo "Available table IDs: 100 (UK), 101 (France), 102-252 (available)"
    echo "Available fwmarks: 0x1 (UK), 0x2 (France), 0x3-0xFF (available)"
    exit 1
fi

COUNTRY="$1"
VPN_IP="$2"
TABLE_ID="$3"
FWMARK="$4"

COUNTRY_LOWER=$(echo "$COUNTRY" | tr '[:upper:]' '[:lower:]')
TABLE_NAME="${COUNTRY_LOWER}_vpn"
IPSET_NAME="${COUNTRY_LOWER}_ips"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🌍 Adding VPN Region: $COUNTRY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Configuration:"
echo "  Country: $COUNTRY"
echo "  Container IP: $VPN_IP"
echo "  Routing Table: $TABLE_NAME (ID: $TABLE_ID)"
echo "  Firewall Mark: $FWMARK"
echo "  IPSet: $IPSET_NAME"
echo ""
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 1
fi

# Add routing table
echo "📋 Adding routing table..."
if ! grep -q "$TABLE_NAME" /etc/iproute2/rt_tables; then
    echo "$TABLE_ID $TABLE_NAME" >> /etc/iproute2/rt_tables
    echo "  ✓ Added $TABLE_NAME to rt_tables"
else
    echo "  ℹ️  Table $TABLE_NAME already exists"
fi

# Add route
echo "🛣️  Configuring route..."
ip route add default via $VPN_IP dev eth0 table $TABLE_NAME
echo "  ✓ Route added: default via $VPN_IP table $TABLE_NAME"

# Add policy rule
echo "⚖️  Adding policy rule..."
ip rule add fwmark $FWMARK table $TABLE_NAME priority $TABLE_ID
echo "  ✓ Policy rule: fwmark $FWMARK → table $TABLE_NAME"

# Create IPSet
echo "📦 Creating IPSet..."
ipset create $IPSET_NAME hash:ip timeout 86400 maxelem 10000 -exist
echo "  ✓ IPSet created: $IPSET_NAME"

# Add iptables rule
echo "🔥 Adding iptables rule..."
iptables -t mangle -A PREROUTING \
    -m set --match-set $IPSET_NAME dst \
    -j MARK --set-mark $FWMARK
echo "  ✓ Mangle rule added"

iptables -t nat -A POSTROUTING \
    -o eth0 -d $VPN_IP \
    -j MASQUERADE
echo "  ✓ NAT rule added"

# Create domain list file
DOMAIN_FILE="/config/domains/${COUNTRY_LOWER}-domains.txt"
if [ ! -f "$DOMAIN_FILE" ]; then
    echo "📝 Creating domain list file..."
    cat > "$DOMAIN_FILE" << EOF
# =============================================================================
# $COUNTRY Streaming Services - Domain List
# =============================================================================
# Add domains for $COUNTRY streaming services here
# One domain per line, comments start with #
#
# Example:
# service.${COUNTRY_LOWER}
# www.service.${COUNTRY_LOWER}
# streaming.${COUNTRY_LOWER}

EOF
    echo "  ✓ Created: $DOMAIN_FILE"
    echo "  ℹ️  Edit this file to add $COUNTRY domains"
fi

echo ""
echo "✅ Region added successfully!"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📝 Next Steps:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "1. Add NordVPN container to docker-compose.yml:"
echo ""
echo "  nordvpn-${COUNTRY_LOWER}:"
echo "    image: ghcr.io/bubuntux/nordvpn:latest"
echo "    container_name: nordvpn-${COUNTRY_LOWER}"
echo "    environment:"
echo "      - TOKEN=\${NORD_TOKEN}"
echo "      - CONNECT=$COUNTRY"
echo "      - TECHNOLOGY=NordLynx"
echo "      - NETWORK=172.20.0.0/16"
echo "    networks:"
echo "      local_net:"
echo "        ipv4_address: $VPN_IP"
echo ""
echo "2. Add domains to: $DOMAIN_FILE"
echo ""
echo "3. Update dns-to-ipset.sh to include $COUNTRY domains"
echo ""
echo "4. Restart services:"
echo "   docker compose restart"
echo ""

