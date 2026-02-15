# 📱 WireGuard Client Configurations

## Available Configs

All configs connect to: **192.168.68.60:51820** (local network)

### Phone Configuration
- **QR Code**: `phone_config.png`
- **Text Config**: `phone_config.txt`
- **Tunnel IP**: 10.13.13.3

### Laptop Configuration  
- **QR Code**: `laptop_config.png`
- **Text Config**: `laptop_config.txt`
- **Tunnel IP**: 10.13.13.4

### TV Configuration
- Located in: `config/wireguard/peer_tv/`
- **Tunnel IP**: 10.13.13.2

### Tablet Configuration
- Located in: `config/wireguard/peer_tablet/`
- **Tunnel IP**: 10.13.13.5

## How to Use

### Mobile Devices (Phone/Tablet):
1. Install WireGuard app
2. Scan the QR code PNG file
3. Toggle connection ON

### Computers (Laptop/Desktop):
1. Install WireGuard from https://www.wireguard.com/install/
2. Import the `.txt` config file
3. Activate tunnel

## Config Details

- **Server**: 192.168.68.60:51820
- **VPN Subnet**: 10.13.13.0/24
- **DNS**: 172.30.0.2 (CoreDNS)
- **Routes**: All traffic (0.0.0.0/0)

## Testing

Once connected, test:
1. **BBC iPlayer**: https://www.bbc.co.uk/iplayer - Try to PLAY a video
2. **France TV**: https://www.france.tv - Try to play a video
3. **Check IP**: https://www.whatismyip.com

## Remote Access

Currently configured for **local network only** (192.168.68.60).

To access from outside your network:
1. Port forward 51820/UDP on your router
2. Update `SERVERURL` in docker-compose.yml to your public IP
3. Restart: `docker compose restart wireguard`
4. Regenerate configs

---

Last updated: 2025-10-28

