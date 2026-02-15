# 🚀 Setup Guide - VPN Gateway

Complete step-by-step setup guide for the VPN routing gateway.

---

## Prerequisites Checklist

Before starting, ensure you have:

- [ ] Docker installed (version 20.10+)
- [ ] Docker Compose installed (version 2.0+)
- [ ] Active NordVPN subscription
- [ ] Linux host with:
  - [ ] 2+ GB RAM
  - [ ] 2+ CPU cores
  - [ ] 20+ GB disk space
- [ ] Root or sudo access
- [ ] Port 51820/UDP available (not blocked by firewall)

---

## Step-by-Step Setup

### Step 1: Get NordVPN Access Token

1. Login to [NordVPN Dashboard](https://my.nordaccount.com/dashboard/nordvpn/)
2. Navigate to "Access Tokens" section
3. Click "Generate New Token"
4. Give it a name (e.g., "VPN Gateway")
5. **Copy the token** (you won't see it again!)

⚠️ **IMPORTANT**: Keep this token secure!

---

### Step 2: Clone Repository

```bash
cd ~
git clone <repository-url> geo_block_vpn
cd geo_block_vpn
```

---

### Step 3: Initial Configuration

```bash
# Run setup script
make setup
```

This creates:
- `.env` file from template
- Required directories
- Sets script permissions

---

### Step 4: Configure Environment

Edit `.env`:

```bash
nano .env
```

**Required settings:**
```bash
NORD_TOKEN=YOUR_TOKEN_HERE  # Paste your NordVPN token

PIHOLE_PASSWORD=secure_password_123  # Choose a strong password
```

**Optional settings:**
```bash
# If you have a static IP or domain
SERVERURL=vpn.yourdomain.com

# Add/remove peer names
PEERS=tv,phone,laptop,tablet,desktop

# Change timezone
TZ=America/New_York
```

Save and exit (Ctrl+X, Y, Enter)

---

### Step 5: Start Services

```bash
make up
```

This will:
1. Pull Docker images (~2-3 GB)
2. Create containers
3. Start services
4. Wait for VPNs to connect
5. Configure routing
6. Populate IP sets

**Expected output:**
```
🚀 Starting VPN Gateway...
[+] Running 6/6
 ✔ Network local_net          Created
 ✔ Container coredns           Started
 ✔ Container pihole            Started
 ✔ Container nordvpn-uk        Started
 ✔ Container nordvpn-fr        Started
 ✔ Container wireguard-gateway Started
 ✔ Container vpn-manager       Started

⏳ Initializing gateway...
✅ VPN Gateway is running!
```

**First startup takes 1-2 minutes** for:
- VPNs to connect
- WireGuard to generate peer configs
- DNS resolution to populate IP sets

---

### Step 6: Verify Status

```bash
make status
```

**Expected output:**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🔍 VPN Endpoint Status Check
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

🌍 UK VPN (NordVPN)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Status:     ✓ Running
Public IP:  194.156.224.55
Location:   United Kingdom ✓
VPN Status: Connected
Server:     uk2145.nordvpn.com
Uptime:     00:05:23

🌍 France VPN (NordVPN)
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Status:     ✓ Running
Public IP:  45.141.123.236
Location:   France ✓
VPN Status: Connected
Server:     fr789.nordvpn.com
Uptime:     00:05:18
```

✅ **All services should show "Running" and "Connected"**

---

### Step 7: Get Client QR Codes

```bash
make qr
```

**Output:**
```
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📱 WireGuard Client QR Codes
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
📱 Peer: peer_tv
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

█████████████████████████████████
██ ▄▄▄▄▄ █▀█ █▄▄▀▄▀▄█ ▄▄▄▄▄ ██
██ █   █ █▀▀▀█ ▀█▀ ▀█ █   █ ██
██ █▄▄▄█ █▀ █▀▀▄█▄█▀█ █▄▄▄█ ██
...
```

**Save these QR codes** - you'll need them to connect devices!

---

### Step 8: Connect a Device

#### On iPhone/Android:

1. Install **WireGuard** app from App Store/Play Store
2. Open the app
3. Tap **"+"** → **"Create from QR code"**
4. Scan the QR code for your device (e.g., `peer_phone`)
5. Name it (e.g., "VPN Gateway")
6. **Toggle ON**

#### On Windows/Mac/Linux:

1. Install WireGuard from [wireguard.com/install](https://www.wireguard.com/install/)
2. Copy config file:
   ```bash
   # Files are in:
   config/wireguard/peer_laptop/peer.conf
   ```
3. In WireGuard app: **Add Tunnel** → **Import from File**
4. Select the `.conf` file
5. **Activate**

---

### Step 9: Test Connection

On your connected device:

1. **Check IP Address:**
   - Visit: [https://whatismyipaddress.com](https://whatismyipaddress.com)
   - Should show your **real IP** (direct connection for non-blocked sites)

2. **Test UK Content:**
   - Visit: [https://www.bbc.co.uk/iplayer](https://www.bbc.co.uk/iplayer)
   - Should work! ✅
   - IP will appear as UK

3. **Test French Content:**
   - Visit: [https://www.france.tv](https://www.france.tv)
   - Should work! ✅
   - IP will appear as French

4. **Test Direct Connection:**
   - Visit: [https://www.netflix.com](https://www.netflix.com)
   - Should work with your **real IP** (faster, no VPN overhead)

---

## Verification Checklist

Run diagnostics:

```bash
make test
```

**All tests should pass:**
```
Test 1: Routing Tables
  ✓ UK VPN routing table configured
  ✓ France VPN routing table configured

Test 2: Policy Routing Rules
  ✓ UK VPN policy rule exists (fwmark 0x1)
  ✓ France VPN policy rule exists (fwmark 0x2)

Test 3: IPSet Configuration
  ✓ UK IPSet exists with 156 entries
  ✓ France IPSet exists with 142 entries

Test 4: IPTables Rules
  ✓ UK packet marking rule exists
  ✓ France packet marking rule exists
  ✓ NAT masquerading rules exist

Test 5: VPN Endpoint Connectivity
  ✓ UK VPN endpoint (172.20.0.10) reachable
  ✓ France VPN endpoint (172.20.0.11) reachable

Test 6: DNS Resolution
  ✓ DNS resolution working (tested: bbc.co.uk)

Test 7: Sample Domain Routing
  ✓ bbc.co.uk (151.101.192.81) is in UK IPSet
  ✓ france.tv (185.123.123.123) is in France IPSet
```

---

## Firewall Configuration

### UFW (Ubuntu/Debian)

```bash
# Allow WireGuard port
sudo ufw allow 51820/udp

# Enable firewall
sudo ufw enable
```

### Firewalld (RHEL/CentOS/Fedora)

```bash
# Allow WireGuard port
sudo firewall-cmd --permanent --add-port=51820/udp
sudo firewall-cmd --reload
```

### iptables (Manual)

```bash
# Allow WireGuard
sudo iptables -A INPUT -p udp --dport 51820 -j ACCEPT
sudo iptables-save > /etc/iptables/rules.v4
```

---

## Router Port Forwarding (Optional)

**For remote access** (connecting when away from home):

1. Login to your router admin panel
2. Navigate to **Port Forwarding** settings
3. Add new rule:
   - **External Port**: 51820
   - **Internal IP**: Your server's local IP (e.g., 192.168.1.100)
   - **Internal Port**: 51820
   - **Protocol**: UDP
4. Save and apply

Update `.env`:
```bash
SERVERURL=your.public.ip.here
# Or use DDNS domain like:
SERVERURL=home.ddns.net
```

Then restart:
```bash
make restart
make qr  # Generate new configs with public IP
```

---

## Next Steps

### Customize Domain Lists

Add more services:

```bash
# Edit UK domains
nano config/domains/uk-domains.txt

# Edit French domains  
nano config/domains/fr-domains.txt

# Update IP sets
make update-ips
```

### Add More Regions

See **README.md** section "Adding New Regions"

### Monitor Traffic

```bash
# Real-time dashboard
make monitor

# Check status
make status

# View logs
make logs
```

### Enable Auto-Start

```bash
# Start on boot
docker compose up -d
```

To make it permanent, add to `/etc/rc.local` or create systemd service.

---

## Troubleshooting

### Services won't start

```bash
# Check logs
make logs

# Verify Docker is running
sudo systemctl status docker

# Check port 51820 is free
sudo netstat -tulpn | grep 51820
```

### VPN won't connect

```bash
# Check VPN status
make status

# View VPN logs
make logs-uk
make logs-fr

# Verify token
docker exec nordvpn-uk nordvpn account
```

### BBC still blocked

```bash
# Update IP sets
make update-ips

# Test routing
make test

# Check UK VPN IP
docker exec nordvpn-uk curl https://api.ipify.org
```

### Can't connect from device

```bash
# Check firewall
sudo ufw status

# Verify gateway is running
docker ps | grep wireguard

# Test from same network first
# Then add port forwarding for remote access

# Regenerate configs
make restart
make qr
```

---

## Support

For issues:
1. Check logs: `make logs`
2. Run tests: `make test`
3. Check status: `make status`
4. Review **README.md** troubleshooting section

---

## Success!

Your VPN gateway is now running! 🎉

- ✅ Services running
- ✅ VPNs connected
- ✅ Routing configured
- ✅ Devices connected
- ✅ Streaming unblocked

**Enjoy! 🍿📺**

