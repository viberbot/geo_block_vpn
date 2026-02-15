# Specification - Diagnose and Fix SNI Proxy Handshake Error

## Overview
This track aims to resolve the `PR_END_OF_FILE_ERROR` encountered when accessing geo-blocked streaming services (e.g., `www.bbc.co.uk`). This error indicates that the SNI Proxy (`proxy-master`) is prematurely closing connections during the TLS handshake. We will update our testing scripts to work with the new `gluetun` architecture and add diagnostic logging to pinpoint the cause of the handshake failure, all while maintaining strict host network isolation.

## Functional Requirements
- **Update Test Scripts:** Migrate all scripts in the `scripts/` directory to use `gluetun-uk` and `gluetun-fr` instead of the old `nordvpn-*` container names.
- **Enhanced Diagnostics:** Update `curl` commands within the scripts to include verbose TLS logging to capture the specific point of failure during the handshake.
- **Verify VPN Exit IPs:** Ensure the updated scripts can still correctly identify and report the public IP addresses of the regional VPN tunnels.
- **Validate Connection Authenticity:** Resolve the `PR_END_OF_FILE_ERROR` so that browsers can verify the authenticity of data received from geo-blocked services.
- **Host Safety:** Ensure all fixes are confined to container configuration and DO NOT modify the host networking stack.

## Acceptance Criteria
- [ ] All scripts in `scripts/` successfully execute using the new container names.
- [ ] A diagnostic report is generated showing the specific TLS handshake error from `proxy-master`.
- [ ] `www.bbc.co.uk` is accessible via a browser (or simulated client) without the `PR_END_OF_FILE_ERROR`.
- [ ] Playwright script (`check-iplayer.js`) successfully captures an unblocked screenshot of BBC iPlayer.
- [ ] Verified that host connectivity remains stable and host routes/iptables are unchanged.

## Out of Scope
- Adding new streaming regions or services.
- Modifying the underlying VPN provider (NordVPN/Gluetun).
