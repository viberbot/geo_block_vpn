#!/bin/bash
#!/bin/bash
# =============================================================================
# Gateway Initialization Script
# - Configures policy routing
# - Starts transparent proxy (Tinyproxy + SNIproxy)
# - Seeds IP sets from domain lists
# =============================================================================

set -e

echo "🎬 Initializing VPN Gateway..."

# Ensure required tools are available (Alpine base)
apk add --no-cache bash curl bind-tools ipset iptables sniproxy tinyproxy

# 1) Configure routing and firewall
if [ -x /scripts/setup-routing.sh ]; then
    /scripts/setup-routing.sh
fi

# 2) Populate IP sets from domain lists
if [ -x /scripts/dns-to-ipset.sh ]; then
    /scripts/dns-to-ipset.sh || true
fi

# 3) Start transparent proxy for HTTP/S interception
if [ -x /scripts/setup-transparent-proxy.sh ]; then
    /scripts/setup-transparent-proxy.sh
fi

echo "✅ Gateway initialization complete!"
tail -f /dev/null
