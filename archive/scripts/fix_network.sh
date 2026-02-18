# Run these commands to fix the network issue:

# Step 1: Remove the problematic routes that are blocking DNS
doas sudo ip route del 1.1.1.1
doas sudo ip route del 110.232.114.22

# Step 2: Add working DNS servers to resolv.conf
doas sudo bash -c 'echo "nameserver 8.8.8.8" > /etc/resolv.conf'
doas sudo bash -c 'echo "nameserver 9.9.9.9" >> /etc/resolv.conf'
doas sudo bash -c 'echo "nameserver 1.1.1.1" >> /etc/resolv.conf'

# Step 3: Restart networking to apply changes
doas sudo systemctl restart systemd-networkd

# Verify it works:
ping -c 2 1.1.1.1
ping -c 2 8.8.8.8
curl -I http://www.google.com | head -3
