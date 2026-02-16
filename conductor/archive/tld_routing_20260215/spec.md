# Specification - TLD-Based Regional Routing

## Overview
This track implements automatic regional routing for all domains ending in specific Top-Level Domains (TLDs). Specifically, all `.fr` traffic will be routed through the French VPN gateway, and all `.uk` and `.co.uk` traffic will be routed through the UK VPN gateway. This is an enhancement to the existing smart DNS redirection which currently relies on explicit domain lists.

## Functional Requirements

### 1. CoreDNS Redirection
- **TLD Catch-all:** CoreDNS must be configured to resolve all A record queries for `.fr`, `.uk`, and `.co.uk` TLDs to the Host IP (`192.168.68.60`).
- **Persistence:** Existing manual `hosts` entries for specific domains (e.g., `disneyplus.com`, `bbc.com`) must be maintained.
- **Priority:** Explicit `hosts` entries should take precedence over TLD catch-all rules if applicable.

### 2. SNI Proxy Routing
- **Regional Mapping:** `sniproxy.conf` must be updated to route traffic based on the requested SNI hostname:
    - Domains matching `.*\.fr$` must be forwarded to the French proxy (`172.30.0.11:443`).
    - Domains matching `.*\.uk$` (including `.co.uk`) must be forwarded to the UK proxy (`172.30.0.10:443`).
- **Legacy Support:** Existing specific routing rules (like `disneyplus.com` to France) must remain functional.

## Non-Functional Requirements
- **Performance:** DNS resolution for these TLDs should remain fast.
- **Stability:** The configuration must not interfere with non-proxied traffic or general DNS lookups for other TLDs.

## Acceptance Criteria
- [ ] Resolving `anydomain.fr` returns `192.168.68.60`.
- [ ] Resolving `anydomain.co.uk` or `anydomain.uk` returns `192.168.68.60`.
- [ ] HTTPS traffic to `google.fr` is successfully routed to the French VPN (verifiable via proxy logs or IP check if possible).
- [ ] HTTPS traffic to `google.co.uk` is successfully routed to the UK VPN.
- [ ] Existing specific unblocking (e.g., BBC iPlayer, France.tv) continues to work as before.

## Out of Scope
- Automatic discovery of new regional VPN gateways.
- Routing for other TLDs not specified here.
