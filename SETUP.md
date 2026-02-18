# 🚀 Setup Guide

Follow these steps to get your Geo-Block Transparent Proxy up and running.

## 📋 Prerequisites

- **Docker & Docker Compose** installed.
- **NordVPN Subscription**: You need an active account and an access token.
- **Static Internal IP**: Your host should have a static internal IP (e.g., 192.168.1.100) so your devices can reliably use it as a DNS server.

---

## ⚙️ Configuration

### 1. Get NordVPN Token
Generate a token at [NordVPN Access Tokens](https://my.nordaccount.com/dashboard/nordvpn/access-tokens).

### 2. Environment Variables
Create or edit your `.env` file:

```bash
# NordVPN Access Token
NORD_TOKEN=your_nordvpn_token_here

# Timezone
TZ=Europe/London
```

### 3. Start the Gateway
Run the following command in the project root:

```bash
docker compose up -d
```

---

## 📱 Client Configuration

To use the gateway, you must point your devices' DNS settings to your host's IP address.

> [!NOTE]
> **DNS Steering**: For the proxy to work, the DNS server must resolve specific domains (like `bbc.co.uk`) to the IP address of this host. If you are not using the included CoreDNS service, you must manually configure your DNS provider to "steer" these domains to this gateway.

### Option A: Router Level (Recommended)
Set your router's LAN/DHCP DNS server to your host's IP. This will automatically unblock all devices in your home.

### Option B: Device Level
- **TV/Apple TV/Android TV**: Go to Network Settings → Manual DNS → Set to host IP.
- **iPhone/Android**: Go to Wi-Fi settings → Configure DNS → Manual → Add host IP.
- **PC/Mac**: Update DNS settings in Network preferences.

---

## ✅ Verification

### 1. Test DNS Redirection
On any device using the gateway DNS, run:
```bash
nslookup bbc.co.uk
```
It should resolve to `172.20.0.120` (the internal proxy-master IP).

### 2. Check VPN Status
Verify that the regional sidecars are connected:
```bash
docker exec gluetun-uk curl https://api.ipify.org
# Should return a UK IP
```

### 3. Verify Proxy Logs
Watch traffic being dispatched in real-time:
```bash
docker compose logs -f proxy-master
```

---

## 🛠️ Adding More Domains

To add a specific domain to a region:
1. Edit `config/coredns/Corefile` to add the domain to the `hosts` block.
2. If it's a new TLD or a complex mapping, update the `proxy-master` command in `docker-compose.yml`.
3. Restart services: `docker compose up -d`.
