# 🌐 Geo-Block VPN Gateway

A **production-grade split-tunnel VPN gateway** that automatically routes geo-restricted streaming traffic through region-specific VPN endpoints while keeping other traffic direct. Built with Docker Compose, WireGuard, and NordVPN.

---

## ✨ Features

- 🎯 **Smart Split-Tunnel Routing** - Only geo-blocked content goes through VPN
- 🚀 **Zero Per-Device Configuration** - Just scan QR code and connect
- 🌍 **Multi-Region Support** - UK, France (easily add more)
- 📱 **Unlimited Devices** - TV, phone, laptop, tablet - all supported
- 🔒 **Secure** - WireGuard encryption, DNS leak protection, kill switch
- 🎬 **Works With**: BBC iPlayer, Disney+ FR, ITV, Channel 4, France TV, and more
- 📊 **Monitoring** - Real-time traffic stats and VPN status
- 🛡️ **Ad Blocking** - Built-in Pi-hole and CoreDNS

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────┐
│                     Internet                            │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐         │
│  │ BBC UK   │    │Disney+ FR│    │ Netflix  │         │
│  └────▲─────┘    └────▲─────┘    └────▲─────┘         │
└───────┼───────────────┼───────────────┼─────────────────┘
        │ UK IP         │ FR IP         │ Direct
  ┌─────┴──────┐  ┌────┴──────┐       │
  │ NordVPN UK │  │NordVPN FR │       │
  └─────▲──────┘  └────▲──────┘       │
        └──────┬───────┘               │
        ┌──────┴───────────────────────┴──────┐
        │   WireGuard Gateway                 │
        │   (Policy-Based Routing)            │
        └──────▲───────────────────────────────┘
               │
        ┌──────┴──────┐
        │ Your Devices│
        └─────────────┘
```

**How it works:**
1. Your devices connect to the WireGuard gateway
2. Gateway inspects packet destinations
3. BBC/UK content → Routes through UK VPN
4. Disney+/French content → Routes through France VPN  
5. Everything else → Direct connection (no VPN)

---

## 📋 Prerequisites

- Docker & Docker Compose
- NordVPN account (active subscription)
- Linux host (recommended) or WSL2/macOS
- 2GB+ RAM, 2+ CPU cores
- Public IP or DDNS for remote access (optional)

---

## 🚀 Quick Start

### 1. Clone & Setup

```bash
git clone <repository-url>
cd geo_block_vpn

# Initial setup
make setup
```

### 2. Configure

Edit `.env` file:
```bash
# Get your NordVPN token from:
# https://my.nordaccount.com/dashboard/nordvpn/access-tokens
NORD_TOKEN=your_nordvpn_token_here

# Set Pi-hole password
PIHOLE_PASSWORD=your_secure_password

# Configure peers (device names)
PEERS=tv,phone,laptop,tablet
```

### 3. Start Services

```bash
make up
```

This will:
- Start all containers (WireGuard, NordVPN UK/FR, DNS servers)
- Configure routing tables and IPTables rules
- Populate IP sets from domain lists
- Generate WireGuard client configs

### 4. Connect Your Devices

```bash
# Show QR codes for all peers
make qr
```

**On your device:**
1. Install [WireGuard](https://www.wireguard.com/install/)
2. Scan the QR code (or import the config file)
3. Toggle connection ON
4. Done! 🎉

---

## 📱 Client Setup

### iOS/Android
1. Install WireGuard app from App Store/Play Store
2. Tap "+" → "Create from QR code"
3. Scan the QR code from `make qr`
4. Tap toggle to connect

### Windows/macOS/Linux
1. Install WireGuard from [wireguard.com](https://www.wireguard.com/install/)
2. Copy config from `config/wireguard/peer_X/peer.conf`
3. Import tunnel → Select config file
4. Activate tunnel

---

## 🎯 Usage

### Common Commands

```bash
make help           # Show all commands
make status         # Check VPN status and public IPs
make monitor        # Real-time traffic monitoring
make logs           # View all logs
make test           # Test routing configuration
make qr             # Show client QR codes
make update-ips     # Update IP sets from domain lists
```

### Management

```bash
# Start/stop services
make up
make down
make restart

# View logs
make logs           # All services
make logs-wireguard # WireGuard only
make logs-uk        # UK VPN only
make logs-fr        # France VPN only

# Monitoring
make status         # VPN status check
make monitor        # Real-time dashboard
make traffic        # Traffic statistics

# Troubleshooting
make test           # Test routing
make shell          # Shell in gateway
make iptables       # View firewall rules
make routes         # View routing tables
```

### Adding New Peers (Devices)

```bash
make add-peer
# Enter peer name when prompted
# Then: make qr
```

Or edit `.env`:
```bash
PEERS=tv,phone,laptop,tablet,new_device
make restart
make qr
```

---

## 🌍 Supported Services

### UK 🇬🇧
- BBC iPlayer, BBC News, BBC Sport
- ITV Hub
- Channel 4 (All 4)
- My5 (Channel 5)
- Sky Go
- BritBox UK
- Now TV
- UKTV Play

### France 🇫🇷
- France TV (France 2, 3, 4, 5, Ô)
- Disney+ France
- TF1, TMC, TFX
- M6, W9, 6ter, Gulli
- Canal+, MyCanal
- Arte France
- OCS
- Salto
- Molotov TV

---

## ➕ Adding More Services

### Add UK Service

```bash
# Edit domain list
echo "www.skygo.com" >> config/domains/uk-domains.txt

# Update IP sets
make update-ips
```

### Add French Service

```bash
echo "www.canalplus.fr" >> config/domains/fr-domains.txt
make update-ips
```

Domain lists are automatically resolved to IPs every 5 minutes.

---

## 🌎 Adding New Regions

Want to add Germany, Spain, or other countries?

```bash
# 1. Add NordVPN container to docker-compose.yml
nordvpn-de:
  image: ghcr.io/bubuntux/nordvpn:latest
  environment:
    - TOKEN=${NORD_TOKEN}
    - CONNECT=Germany
    - TECHNOLOGY=NordLynx
    - NETWORK=172.20.0.0/16
  networks:
    local_net:
      ipv4_address: 172.20.0.12

# 2. Use helper script
docker exec wireguard-gateway /scripts/add-region.sh Germany 172.20.0.12 102 0x3

# 3. Create domain list
touch config/domains/germany-domains.txt
# Add German streaming service domains

# 4. Update dns-to-ipset.sh to process Germany domains

# 5. Restart
make restart
```

---

## 🔧 Configuration

### Environment Variables (`.env`)

```bash
# NordVPN
NORD_TOKEN=your_token                # Required

# WireGuard
SERVERURL=auto                       # Your public IP/domain or 'auto'
SERVERPORT=51820                     # WireGuard port
PEERS=tv,phone,laptop                # Comma-separated peer names
INTERNAL_SUBNET=10.13.13.0/24        # VPN subnet

# Pi-hole
PIHOLE_PASSWORD=admin123             # Web interface password

# Network
DOCKER_SUBNET=172.20.0.0/16          # Docker network subnet
```

### Domain Lists

- **UK**: `config/domains/uk-domains.txt` (~70 domains)
- **France**: `config/domains/fr-domains.txt` (~60 domains)

Format:
```
# Comments start with #
bbc.co.uk
www.bbc.co.uk
iplayer.bbc.co.uk
```

### Routing Tables

- `uk_vpn` (table 100) → Routes through 172.20.0.10 (UK VPN)
- `fr_vpn` (table 101) → Routes through 172.20.0.11 (France VPN)

View with:
```bash
make routes
```

---

## 📊 Monitoring

### Real-Time Dashboard

```bash
make monitor
```

Shows:
- VPN status (online/offline)
- Connected clients
- IPSet statistics
- Traffic counters
- System resources

### Traffic Statistics

```bash
make traffic
```

Shows packet counts for UK/FR routed traffic.

### VPN Status

```bash
make status
```

Shows:
- VPN connection status
- Public IP addresses
- Current server
- Connection uptime

---

## 🔍 Troubleshooting

### Issue: "Container not starting"

```bash
# Check logs
make logs

# Check docker
docker ps -a

# Verify .env has NORD_TOKEN set
grep NORD_TOKEN .env
```

### Issue: "VPN not connecting"

```bash
# Check VPN status
make status

# Check VPN logs
make logs-uk
make logs-fr

# Verify NordVPN token is valid
docker exec nordvpn-uk nordvpn account
```

### Issue: "BBC iPlayer still blocked"

```bash
# Test routing
make test

# Check if IPs are in IPSet
docker exec wireguard-gateway ipset list uk_ips | grep -E "151.101|212.58"

# Manually update IPs
make update-ips

# Check UK VPN is connected
make status
```

### Issue: "Slow speeds"

```bash
# Check VPN server load
docker exec nordvpn-uk nordvpn status

# Switch to different server
docker exec nordvpn-uk nordvpn connect United_Kingdom

# Check direct routing for non-geo-blocked content
make monitor
# Non-blocked sites should show 0 packets in VPN routes
```

### Issue: "Can't connect to gateway"

```bash
# Check WireGuard is running
docker ps | grep wireguard

# Check firewall allows port 51820/udp
sudo ufw allow 51820/udp

# Verify public IP in .env
grep SERVERURL .env

# Regenerate configs
make restart
make qr
```

### Debug Mode

```bash
# Full system check
make test

# View routing rules
make rules

# View IPTables rules
make iptables

# Check IPSets
make ipsets

# Shell access
make shell
```

---

## 🔒 Security

### Features
- ✅ WireGuard encryption (ChaCha20-Poly1305)
- ✅ DNS leak protection (all DNS through gateway)
- ✅ VPN kill switch (traffic drops if VPN disconnects)
- ✅ No SSL termination (your traffic is end-to-end encrypted)
- ✅ Private key authentication (no passwords)

### Best Practices
- Keep NordVPN token secure (in `.env`, not in Git)
- Use strong Pi-hole password
- Regularly update: `docker compose pull && make restart`
- Enable firewall: `ufw allow 51820/udp`
- Monitor logs: `make logs`

---

## 📈 Performance

### Typical Latency
| Route Type | Additional Latency |
|------------|-------------------|
| Direct (Netflix) | +2-5ms |
| UK VPN (BBC) | +50-100ms |
| France VPN (Disney+) | +60-120ms |

### Bandwidth
- **Direct**: ~950 Mbps on 1Gbps connection
- **Through VPN**: ~100-500 Mbps (depends on NordVPN server)
- **CPU Usage**: <30% on modern CPU

### Resource Usage
- **WireGuard**: 256MB RAM, 0.5 CPU
- **NordVPN (each)**: 256MB RAM, 0.3 CPU
- **DNS**: 640MB RAM, 0.3 CPU
- **Total**: ~1.4GB RAM, 1.4 CPU cores

---

## 💾 Backup & Recovery

### Backup Configurations

```bash
make backup
```

Creates `backups/vpn-gateway-backup-YYYYMMDD-HHMMSS.tar.gz`

### Restore

```bash
# Stop services
make down

# Extract backup
tar -xzf backups/vpn-gateway-backup-*.tar.gz

# Start services
make up
```

### Migration

```bash
# On old host
make backup

# Transfer backup file to new host
scp backups/vpn-gateway-backup-*.tar.gz newhost:/path/

# On new host
tar -xzf vpn-gateway-backup-*.tar.gz
make up
```

---

## 🆘 Support

### Logs Location
- Gateway: `docker logs wireguard-gateway`
- DNS resolution: `config/logs/dns-resolution.log`
- Cron: `config/logs/cron.log`

### Common Fixes
```bash
# Reset everything
make down
make clean
make setup
make up

# Reset routing only
make restart
docker exec wireguard-gateway /scripts/init-gateway.sh

# Reset DNS resolution
make update-ips
```

### Getting Help
1. Check logs: `make logs`
2. Run diagnostics: `make test`
3. Check VPN status: `make status`
4. Review this README

---

## 📄 License

This project is open source. Use at your own risk.

**Note:** You need an active NordVPN subscription to use this gateway.

---

## 🙏 Acknowledgments

Built with:
- [WireGuard](https://www.wireguard.com/) - Fast, modern VPN
- [NordVPN](https://nordvpn.com/) - VPN provider
- [Pi-hole](https://pi-hole.net/) - Ad blocking
- [CoreDNS](https://coredns.io/) - DNS server
- [Docker](https://www.docker.com/) - Containerization

---

## 🎉 You're Ready!

```bash
# Final checklist:
make setup    # ✓ Create config
vim .env      # ✓ Add NordVPN token
make up       # ✓ Start services
make qr       # ✓ Get QR codes
# ✓ Connect devices
# ✓ Watch BBC iPlayer! 🎬
```

**Enjoy unrestricted streaming! 🍿**

