#!/bin/bash
# Setup NordVPN container to act as a router for gateway traffic

echo "🔧 Configuring VPN container as router..."

# Allow forwarding from gateway
iptables -A FORWARD -s 172.30.0.20 -j ACCEPT
iptables -A FORWARD -s 10.13.13.0/24 -j ACCEPT

# Allow forwarding to internet
iptables -A FORWARD -d 0.0.0.0/0 -j ACCEPT

# NAT outgoing traffic (already have MASQUERADE but let's be explicit)
iptables -t nat -A POSTROUTING -s 172.30.0.20 -o nordlynx -j MASQUERADE
iptables -t nat -A POSTROUTING -s 10.13.13.0/24 -o nordlynx -j MASQUERADE

# Ensure we can accept traffic on eth0
iptables -I INPUT -i eth0 -s 172.30.0.0/16 -j ACCEPT
iptables -I INPUT -i eth0 -s 10.13.13.0/24 -j ACCEPT

echo "✅ VPN container routing configured"
echo ""
echo "Firewall status:"
iptables -L FORWARD -n -v | head -10

