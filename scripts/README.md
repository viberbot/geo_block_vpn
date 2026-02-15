# 📜 VPN Gateway Scripts

## ⚠️ CRITICAL WARNING
**DO NOT RUN THESE SCRIPTS DIRECTLY ON THE HOST MACHINE.**

These scripts are designed to run **inside** the Docker containers (specifically the gateway/proxy containers). Running them on the host may:
1. Hijack your host's internet connection.
2. Modify your host's `iptables` and routing tables.
3. Cause loss of DNS resolution on the host.

## Script Overview

- `init-gateway.sh`: Primary entrypoint for the gateway container. Orchestrates the setup of routing and proxies.
- `setup-routing.sh`: Configures internal policy routing (FWMARK, IPSet) *within the container*.
- `dns-to-ipset.sh`: Resolves domain lists and populates internal IPSets for routing.
- `setup-transparent-proxy.sh`: Configures SNIproxy/Tinyproxy for SSL/HTTP interception.
- `monitor.sh`: Provides a real-time dashboard of internal container traffic.
- `check-vpn-status.sh`: Verifies the public IP of the regional VPN containers.

## Development & Troubleshooting
If you need to run these, use `docker exec`:
```bash
# Example: Check routing inside the container
docker exec -it proxy-master /scripts/monitor.sh
```
