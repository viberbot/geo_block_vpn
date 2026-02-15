# Specification - Analyze and Fix Host Networking Stack Interference

## Overview
This track aims to diagnose and resolve a critical issue where the Docker configuration for the Geo-Block VPN gateway interfered with the host machine's networking stack, causing a loss of internet connectivity. The fix will involve transitioning to a strictly isolated Docker bridge network and ensuring no host-level network modifications (iptables, routing) are performed by the containers or their initialization scripts.

## Functional Requirements
- **Host Connectivity Protection:** The host machine must maintain stable internet connectivity regardless of whether the containers are running, stopped, or misconfigured.
- **Strict Isolation:** All services (Gluetun, SNI Proxy, Pi-hole, CoreDNS) must run within a private Docker bridge network.
- **Service Communication:** Services within the bridge network must be able to communicate with each other and reach the internet through the regional VPN tunnels provided by Gluetun.
- **DNS-Based Access:** Client devices on the local network should be able to use the gateway's Pi-hole/CoreDNS IP as their primary DNS without any modification to the host's own DNS or routing settings.

## Non-Functional Requirements
- **Robustness:** The setup should handle container failures gracefully without impacting the host.
- **Maintainability:** Networking configuration should be centralized in `docker-compose.yml` and clearly documented.

## Acceptance Criteria
- [ ] Verified that the host machine can ping external IPs (e.g., 8.8.8.8) and resolve domains while the gateway is active.
- [ ] Verified that the host's `ip route` and `iptables` (on the host side) remain unchanged after `docker compose up`.
- [ ] Verified that a test client using the gateway's DNS can successfully unblock a geo-restricted service (e.g., via `curl` through the SNI proxy).
- [ ] Verified that the host's primary network interface is NOT being used as a bridge or gateway by the containers in a way that hijacks host traffic.
