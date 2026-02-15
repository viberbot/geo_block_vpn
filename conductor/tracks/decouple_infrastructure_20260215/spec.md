# Specification - Decouple Geo-Block Gateway from Global Infrastructure

## Overview
This track aims to streamline the `geo_block_vpn` project by removing "global" configurations that do not directly contribute to its core mission: unblocking geo-restricted streaming content. We will separate the stacks to ensure that the Geo-Block Gateway functions as a specialized component within a larger infrastructure, adhering to a "Chain of Responsibility" model.

## Functional Requirements
- **Configuration Cleanup:** Remove all non-geo-unblocking definitions (e.g., `grandview` domains, global Nginx settings, general Pi-hole lists) from the local configuration files.
- **Implement DNS Forwarding:** Configure CoreDNS to explicitly handle geo-blocked domain rewrites first, then forward all other queries to a designated "Global Infrastructure" DNS server (e.g., the original `vtuneemu` Pi-hole or CoreDNS).
- **Service Specialization:** Ensure `docker-compose.yml` only includes services essential for the VPN gateway and its specialized SNI proxying.
- **Maintain Connectivity:** Client devices must still be able to access both local services (via forwarding) and geo-blocked content (via specialized routing) using the same gateway DNS IP.

## Non-Functional Requirements
- **Modularity:** The Geo-Block Gateway should be easily removable or replaceable without breaking the core functionality of the global infrastructure.
- **Maintainability:** Clear separation between "what is local/global" should be evident in the configuration file structure.

## Acceptance Criteria
- [ ] `Corefile` only contains `rewrite` or `hosts` rules for geo-blocked domains.
- [ ] `docker-compose.yml` no longer contains redundant `pihole` or global proxy definitions.
- [ ] `dig @gateway_ip agency.grandview` successfully resolves to the correct internal IP via forwarding.
- [ ] `dig @gateway_ip bbc.co.uk` successfully resolves to the host IP (for SNI proxying).
- [ ] `scripts/simulate-client.sh` and `scripts/check-iplayer.js` both pass, confirming streaming unblocking still works.

## Out of Scope
- Migrating the "Global Infrastructure" (e.g., `vtuneemu` project) itself.
- Changing the underlying VPN or SNI proxy technology.
