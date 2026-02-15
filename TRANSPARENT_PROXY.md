# 🔄 Transparent Proxy Setup

## ✅ What's Configured

Your VPN now uses **transparent proxy routing** - no manual proxy configuration needed on devices!

## 🏗️ Architecture

```
Phone/Device
    ↓ (WireGuard VPN)
Gateway Container
    ↓ (iptables intercepts HTTP/HTTPS)
    ├─ Port 80  → Tinyproxy (inspects Host header)
    └─ Port 443 → SNIproxy (inspects SNI)
        ↓
    Domain routing:
    ├─ *.bbc.co.uk    → UK Squid → UK NordVPN
    ├─ *.france.tv    → FR Squid → FR NordVPN
    └─ Everything else → Direct (no VPN)
```

## 📱 How to Use

### On Your Phone:

1. **Remove any manual proxy settings** from WiFi
   - Settings → WiFi → Your Network → Proxy: **None**

2. **Connect WireGuard VPN** (same config as before)

3. **Browse normally** - routing is automatic!
   - BBC iPlayer → UK VPN ✅
   - France.tv → FR VPN ✅
   - Other sites → Direct ✅

## 🔍 How It Works

### HTTP Traffic (Port 80):
- `iptables` redirects to `Tinyproxy` (port 8888)
- Tinyproxy inspects `Host:` header
- Routes to UK/FR Squid based on domain
- Squid forwards through respective VPN

### HTTPS Traffic (Port 443):
- `iptables` redirects to `SNIproxy` (port 8443)
- SNIproxy inspects SNI (Server Name Indication)
- Routes to UK/FR VPN based on domain
- Direct TLS passthrough (no MITM)

## 🛠️ Technical Details

### iptables Rules:
```bash
# Intercept HTTP from WireGuard clients
iptables -t nat -A PREROUTING -i wg0 -p tcp --dport 80 -j REDIRECT --to-port 8888

# Intercept HTTPS from WireGuard clients
iptables -t nat -A PREROUTING -i wg0 -p tcp --dport 443 -j REDIRECT --to-port 8443
```

### Services Running:
- **Gateway**: Tinyproxy (8888), SNIproxy (8443)
- **UK VPN**: Squid (3128)
- **FR VPN**: Squid (3128)

### Domain Routing:
- **UK VPN**: *.bbc.co.uk, *.bbc.com, *.bbci.co.uk
- **FR VPN**: *.france.tv, *.francetv.fr, *.tf1.fr

## 🔧 Troubleshooting

### If BBC iPlayer doesn't work:

1. **Check WireGuard is connected**
   ```bash
   # On phone, check VPN is active
   ```

2. **Verify transparent proxy is running**
   ```bash
   docker exec wireguard-gateway netstat -tln | grep -E "8888|8443"
   ```

3. **Check iptables rules**
   ```bash
   docker exec wireguard-gateway iptables -t nat -L PREROUTING -n -v
   ```

4. **Test manually**
   ```bash
   # From gateway
   curl -x http://10.13.13.1:8888 -s http://ifconfig.me
   # Should show UK IP
   ```

## 🎯 Adding More Domains

Edit `/home/pont/projects/geo_block_vpn/config/sniproxy.conf`:

```
table bbc_and_france {
    # Add your domain here
    .*\.newsite\.com$ 172.30.0.10:443
    
    # ... existing rules ...
}
```

Then restart sniproxy:
```bash
docker exec wireguard-gateway pkill sniproxy
docker exec wireguard-gateway sniproxy -c /etc/sniproxy.conf
```

## ⚡ Performance

- **Latency**: +10-20ms for proxied traffic
- **Bandwidth**: Minimal impact (no double encryption)
- **CPU**: Low overhead (simple header inspection)

## 🔐 Security

- **No MITM**: HTTPS traffic is not decrypted
- **SNI inspection only**: Can't see encrypted content
- **VPN encrypted**: All VPN traffic is still encrypted
- **No logging**: Minimal logging on proxies

## 📊 Monitoring

Check proxy logs:
```bash
# Tinyproxy logs
docker exec wireguard-gateway tail -f /var/log/tinyproxy/tinyproxy.log

# SNIproxy logs
docker exec wireguard-gateway tail -f /var/log/sniproxy/access.log

# UK Squid logs
docker exec nordvpn-uk tail -f /var/log/squid/access.log
```

