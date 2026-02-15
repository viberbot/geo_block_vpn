# 📱 How to Connect Your Devices

## QR Codes Available

The QR code PNG files are in the project directory:
- `phone_config.png` - For your phone
- `laptop_config.png` - For your laptop

## Quick Setup

### On iPhone/Android:

1. **Install WireGuard**
   - iOS: App Store → "WireGuard"
   - Android: Play Store → "WireGuard"

2. **Scan QR Code**
   - Open WireGuard app
   - Tap "+" → "Create from QR code"
   - Scan `phone_config.png`
   - Give it a name like "VPN Gateway"

3. **Connect**
   - Toggle the switch to ON
   - That's it!

### On Computer:

1. **Install WireGuard**
   - Download from: https://www.wireguard.com/install/

2. **Import Config**
   - Open WireGuard app
   - Click "Import tunnel(s) from file"
   - Select: `config/wireguard/peer_laptop/peer_laptop.conf`
   - Or scan `laptop_config.png` if your app supports it

3. **Activate**
   - Click "Activate"

## Testing

Once connected, test these sites:

### ✅ UK Content (via UK VPN):
- **BBC iPlayer**: https://www.bbc.co.uk/iplayer
  - Try to **PLAY a video** (not just browse)
  - Should work without "not available" message

- **ITV Hub**: https://www.itv.com
- **Channel 4**: https://www.channel4.com

### ✅ French Content (via France VPN):
- **France TV**: https://www.france.tv
  - Try to play a video
  - Should work!

- **TF1**: https://www.tf1.fr

### ✅ Check Your IP:
- Visit: https://www.whatismyip.com
- When accessing UK sites, should show: **UK IP**
- When accessing French sites, should show: **French IP**
- Other sites: **Your real IP** (direct, faster)

## Troubleshooting

### Can't connect to VPN:
- Check port 51820/UDP is open in your firewall
- If remote: Set up port forwarding on your router

### Sites still blocked:
- Wait 5 minutes for DNS resolution to populate IPSets
- Check: `make test`
- Run: `make update-ips`

### Slow speeds:
- This is normal for VPN traffic
- Direct traffic (Netflix, etc.) should be full speed

## Configuration Details

**Your VPN Details:**
- **Gateway IP**: (Check with `make status`)
- **VPN Subnet**: 10.13.13.0/24
- **DNS**: 172.30.0.2 (CoreDNS)
- **UK VPN Exit**: Check with `docker exec nordvpn-uk nordvpn status`
- **FR VPN Exit**: Check with `docker exec nordvpn-fr nordvpn status`

## What's Routing Where?

When connected to the VPN:

```
┌─────────────────────────────────────────────┐
│ Your Device                                 │
│ (Phone/Laptop)                              │
└──────────────┬──────────────────────────────┘
               │ WireGuard Tunnel
               ▼
┌─────────────────────────────────────────────┐
│ Gateway (Policy Routing)                    │
│                                             │
│  ┌──────────────┐  ┌──────────────┐       │
│  │  UK Domains  │  │  FR Domains  │       │
│  │  → UK VPN    │  │  → FR VPN    │       │
│  └──────────────┘  └──────────────┘       │
│                                             │
│  Everything else → Direct                   │
└─────────────────────────────────────────────┘
```

**UK Domains** (via UK VPN):
- bbc.co.uk, bbc.com
- itv.com, channel4.com
- my5.tv, skygo.co.uk
- etc. (see `config/domains/uk-domains.txt`)

**French Domains** (via France VPN):
- france.tv, tf1.fr
- 6play.fr, canalplus.com
- disneyplus.com (when accessing French content)
- etc. (see `config/domains/fr-domains.txt`)

**Everything Else**:
- Netflix → Direct
- YouTube → Direct
- Google → Direct
- Your bank → Direct
- Maximum speed!

---

## 🎉 That's It!

You now have a smart VPN that:
- ✅ Unblocks UK streaming (BBC iPlayer, ITV, etc.)
- ✅ Unblocks French streaming (France TV, TF1, etc.)
- ✅ Keeps other traffic fast (direct connection)
- ✅ Works on ALL your devices with ONE setup
- ✅ Zero per-device configuration

**Enjoy! 🍿📺**

