# ⚡ Quick Start - VPN Gateway

Get up and running in 5 minutes!

---

## Prerequisites

- ✅ Docker & Docker Compose installed
- ✅ NordVPN account with active subscription

---

## Setup (5 Minutes)

### 1. Get NordVPN Token
Visit: https://my.nordaccount.com/dashboard/nordvpn/access-tokens
Click "Generate New Token" and copy it.

### 2. Clone & Configure

```bash
cd /home/pont/projects/geo_block_vpn

# Setup
make setup

# Edit .env and add your token
nano .env
# Set: NORD_TOKEN=your_token_here
# Save: Ctrl+X, Y, Enter
```

### 3. Start Services

```bash
make up
```

Wait ~2 minutes for services to initialize.

### 4. Check Status

```bash
make status
```

Should show:
- ✓ UK VPN: Connected (UK IP)
- ✓ France VPN: Connected (FR IP)

### 5. Get Client QR Codes

```bash
make qr
```

### 6. Connect Your Device

**On Phone/Tablet:**
1. Install WireGuard app
2. Scan QR code
3. Toggle ON

**On Computer:**
1. Install WireGuard
2. Import config from `config/wireguard/peer_*/peer.conf`
3. Activate

### 7. Test!

Visit on your device:
- ✅ https://www.bbc.co.uk/iplayer (should work!)
- ✅ https://france.tv (should work!)
- ✅ https://www.netflix.com (should work, direct)

---

## Done! 🎉

Your VPN gateway is running!

### Useful Commands

```bash
make status      # Check VPN status
make monitor     # Real-time dashboard
make logs        # View logs
make test        # Test routing
make help        # Show all commands
```

### Troubleshooting

**VPN won't connect:**
```bash
make logs-uk     # Check UK VPN logs
make logs-fr     # Check FR VPN logs
```

**BBC still blocked:**
```bash
make update-ips  # Update IP lists
make test        # Test routing
```

**Can't connect from device:**
```bash
sudo ufw allow 51820/udp  # Allow port
make restart              # Restart services
```

### Next Steps

- 📖 Read [README.md](README.md) for full documentation
- 🏗️ Read [ARCHITECTURE.md](ARCHITECTURE.md) for technical details
- 📋 Read [SETUP.md](SETUP.md) for detailed setup guide

---

**Enjoy unrestricted streaming! 🍿**

