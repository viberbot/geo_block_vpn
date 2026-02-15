#!/bin/bash
# =============================================================================
# Transparent Proxy Setup Script (SNIproxy & Tinyproxy)
# =============================================================================
# This script installs and configures SNIproxy and Tinyproxy to handle
# transparent redirection of HTTP/HTTPS traffic from VPN clients.
# =============================================================================

set -e

echo "🛠️  Setting up Transparent Proxy..."

# 1. Install required packages
echo "📦 Installing SNIproxy and Tinyproxy..."
# Add testing repo for sniproxy if on Alpine
if [ -f /etc/alpine-release ]; then
    if ! grep -q "testing" /etc/apk/repositories; then
        echo "http://dl-cdn.alpinelinux.org/alpine/edge/testing" >> /etc/apk/repositories
    fi
    apk update &>/dev/null
    apk add --no-cache sniproxy tinyproxy &>/dev/null
else
    echo "⚠️  Not an Alpine system, skipping package installation. Please install sniproxy and tinyproxy manually."
fi

# 2. Create log directories and files
echo "📂 Creating log directories..."
mkdir -p /var/log/sniproxy /var/log/tinyproxy
touch /var/log/sniproxy/access.log /var/log/sniproxy/error.log
chown nobody:nogroup /var/log/tinyproxy/tinyproxy.log 2>/dev/null || true
# Ensure config files are readable by the proxy users
chown nobody:nogroup /configs_all/tinyproxy.conf 2>/dev/null || true
chown daemon:daemon /configs_all/sniproxy.conf 2>/dev/null || true

# 3. Configure IPTables Redirection
echo "🔥 Configuring IPTables for transparent redirection..."

# Intercept HTTP (Port 80) from WireGuard clients and redirect to Tinyproxy (8888)
iptables -t nat -D PREROUTING -i wg0 -p tcp --dport 80 -j REDIRECT --to-port 8888 2>/dev/null || true
iptables -t nat -A PREROUTING -i wg0 -p tcp --dport 80 -j REDIRECT --to-port 8888
echo "    ✓ Redirect: Port 80 → 8888 (Tinyproxy)"

# Intercept HTTPS (Port 443) from WireGuard clients and redirect to SNIproxy (8443)
iptables -t nat -D PREROUTING -i wg0 -p tcp --dport 443 -j REDIRECT --to-port 8443 2>/dev/null || true
iptables -t nat -A PREROUTING -i wg0 -p tcp --dport 443 -j REDIRECT --to-port 8443
echo "    ✓ Redirect: Port 443 → 8443 (SNIproxy)"

# 4. Start Services
echo "🚀 Starting services..."

# Kill existing instances if running
pkill tinyproxy || true
pkill sniproxy || true

# Start Tinyproxy
if [ -f /configs_all/tinyproxy.conf ]; then
    tinyproxy -c /configs_all/tinyproxy.conf
    echo "    ✓ Tinyproxy started"
else
    echo "    ✗ Tinyproxy config not found at /configs_all/tinyproxy.conf"
fi

# Start SNIproxy
if [ -f /configs_all/sniproxy.conf ]; then
    # Ensure pidfile directory exists
    mkdir -p /var/run
    sniproxy -c /configs_all/sniproxy.conf
    echo "    ✓ SNIproxy started"
else
    echo "    ✗ SNIproxy config not found at /configs_all/sniproxy.conf"
fi

echo "✅ Transparent Proxy setup complete!"
