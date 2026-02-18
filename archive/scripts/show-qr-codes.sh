#!/bin/bash
# =============================================================================
# Show WireGuard QR Codes Script
# =============================================================================
# Displays QR codes for all WireGuard peer configurations
# =============================================================================

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📱 WireGuard Client QR Codes"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

CONFIG_DIR="/config"

if [ ! -d "$CONFIG_DIR" ]; then
    echo "❌ Error: Config directory not found"
    echo "   This script must be run inside the WireGuard container"
    echo "   Or mount the config volume to /config"
    exit 1
fi

# Find all peer directories
PEERS=$(find "$CONFIG_DIR" -maxdepth 1 -type d -name "peer_*" | sort)

if [ -z "$PEERS" ]; then
    echo "⚠️  No peer configurations found"
    echo "   Peers are generated when the WireGuard container first starts"
    exit 1
fi

for peer_dir in $PEERS; do
    peer_name=$(basename "$peer_dir")
    peer_conf="$peer_dir/peer.conf"
    peer_png="$peer_dir/peer.png"
    
    if [ -f "$peer_conf" ]; then
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo "📱 Peer: $peer_name"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        
        # Show QR code if image exists
        if [ -f "$peer_png" ]; then
            echo "QR Code: $peer_png"
            
            # Try to display QR in terminal if qrencode is available
            if command -v qrencode &>/dev/null; then
                qrencode -t ANSIUTF8 < "$peer_conf"
            else
                echo "  (Install qrencode to display QR in terminal)"
                echo "  Or scan: $peer_png"
            fi
        fi
        
        echo ""
        echo "Configuration file: $peer_conf"
        echo ""
        echo "Configuration:"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        cat "$peer_conf"
        echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
        echo ""
        echo ""
    fi
done

echo "📝 Instructions:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "On your device:"
echo "  1. Install WireGuard app"
echo "  2. Tap 'Add Tunnel' → 'Create from QR code'"
echo "  3. Scan the QR code above"
echo "  4. Toggle connection ON"
echo ""
echo "Alternative (manual):"
echo "  1. Copy the configuration text above"
echo "  2. Save as 'tunnel.conf'"
echo "  3. Import into WireGuard app"
echo ""
echo "Testing:"
echo "  • Visit: https://whatismyipaddress.com"
echo "  • Visit: https://www.bbc.co.uk/iplayer (should work)"
echo "  • Visit: https://france.tv (should work)"
echo ""

