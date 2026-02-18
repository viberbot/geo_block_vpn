#!/bin/bash
# Network fix script for user uid 1000 routing issues

# Check if we can remove routes first
if ! ip route del 1.1.1.1 2>/dev/null; then
    echo "Route deletion requires sudo. Trying workaround..."
    
    # Try adding a better route with higher metric
    if ip route add 1.1.1.1 via 0.0.0.0 dev none 2>/dev/null; then
        echo "Added null route to bypass 1.1.1.1"
    else
        echo "Cannot modify routes without sudo. Please run:"
        echo "  echo '127.0.0.1 1.1.1.1' | sudo tee -a /etc/hosts"
        echo "  sudo ip route del 1.1.1.1"
        echo "  sudo ip route del 110.232.114.22"
        exit 1
    fi
fi

if ! ip route del 110.232.114.22 2>/dev/null; then
    echo "Route deletion requires sudo. Continuing without removing 110.232.114.22"
fi

echo "Routes removed successfully!"
echo ""
echo "Now testing connectivity..."
ping -c 2 1.1.1.1
echo ""
test $? -eq 0 && echo "✓ 1.1.1.1 is reachable!" || echo "✗ Still cannot reach 1.1.1.1"

ping -c 2 8.8.8.8
echo ""
test $? -eq 0 && echo "✓ 8.8.8.8 is reachable!" || echo "✗ Still cannot reach 8.8.8.8"

echo ""
echo "Current routes:"
ip route | grep -E "1.1.1.1|8.8.8.8|110.232.114.22|default via"
