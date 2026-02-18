# 🌐 Geo-Block Transparent Proxy Gateway

A **DNS-based SNI Proxy gateway** that automatically routes geo-restricted streaming traffic through region-specific VPN endpoints. No VPN client required on your devices!

---

## ✨ Features

- 🎯 **Transparent Routing** - No VPN client needed on TV, Phone, or Laptop.
- 🚀 **Zero Per-Device Config** - Just set your DNS to this gateway's IP.
- 🌍 **Multi-Region Support** - UK and France (easily expandable).
- 🎬 **Works With**: BBC iPlayer, Disney+ FR, ITV, France TV, and more.
- 🔒 **Secure** - End-to-end TLS (no SSL termination), NordVPN WireGuard (NordLynx) backends.
- 🛡️ **Ad Blocking** - Integrated with Pi-hole.

---

## 🏗️ Architecture

This project uses an **SNI Proxy Dispatcher** model:

> [!IMPORTANT]
> **DNS Resolution is Required**: This gateway does NOT automatically intercept traffic. You must configure your network's DNS (e.g., using the included CoreDNS/Pi-hole or your own) to resolve geo-blocked domains to the `proxy-master` IP.

1. **CoreDNS** (or your own DNS) identifies geo-blocked domains and resolves them to the gateway's internal IP.
2. **proxy-master** (SNI Proxy) receives the TLS connection, inspects the SNI hostname.
3. Traffic is dispatched to a **Regional Sidecar** (UK or France).
4. The sidecar exits via a **Gluetun** container connected to NordVPN.

```mermaid
graph LR
    Device[Client Device] -->|DNS Query| CoreDNS
    CoreDNS -->|172.20.0.120| Device
    Device -->|HTTPS| ProxyMaster[proxy-master]
    ProxyMaster -->|Match *.uk| ProxyUK[proxy-uk + VPN]
    ProxyMaster -->|Match *.fr| ProxyFR[proxy-fr + VPN]
    ProxyUK -->|UK IP| BBC[BBC/ITV]
    ProxyFR -->|FR IP| FranceTV[France.tv]
```

---

## 🚀 Quick Start

### 1. Configure

Edit `.env` file:
```bash
# Get your NordVPN token from:
# https://my.nordaccount.com/dashboard/nordvpn/access-tokens
NORD_TOKEN=your_nordvpn_token_here

# Set timezone
TZ=Europe/London
```

### 2. Start Services

```bash
docker compose up -d
```

### 3. Use on Your Devices

Change the **DNS Server** on your TV, Phone, or Router to the IP address of the host running this gateway.

---

## 🌍 Supported Regions

### UK 🇬🇧
- BBC iPlayer, ITV, Channel 4, My5, Sky Go
- Any `.uk` or `.co.uk` domain (Automatic)

### France 🇫🇷
- France.tv, Disney+ (FR), TF1, 6play, Canal+
- Any `.fr` domain (Automatic)

---

## 🔧 Component Overview

- **proxy-master**: The dispatcher (SNI Proxy).
- **gluetun-uk / gluetun-fr**: VPN connectors using NordLynx.
- **proxy-uk / proxy-fr**: Regional exit proxies.
- **CoreDNS**: Smart DNS redirection logic.
- **Pi-hole**: Ad blocking and upstream DNS.

---

## 🔍 Troubleshooting

### Test DNS Redirection
```bash
nslookup www.bbc.co.uk <GATEWAY_IP>
# Should return 172.20.0.120
```

### Check VPN Connectivity
```bash
docker exec gluetun-uk curl https://api.ipify.org
# Should return a UK IP address
```

### View Logs
```bash
docker compose logs -f proxy-master
```

---

## 📄 License
Open source. Use at your own risk. Requires a NordVPN subscription.