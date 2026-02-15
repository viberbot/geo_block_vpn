# Technology Stack - Geo-Block VPN Gateway

## 🏗️ Core Infrastructure
- **Orchestration:** Docker Compose (Service management and container networking)
- **Base OS:** Alpine Linux (Small, secure footprint for containers)

## 🌐 Networking & VPN
- **VPN Client:** Gluetun (Robust NordVPN/WireGuard client with built-in kill switch)
- **Redirection:** SNI Proxy (Transparent SSL/TLS routing without certificate termination)
- **Tunneling:** WireGuard (Utilized *within* Gluetun for high-performance VPN links)

## 🔍 DNS & Privacy
- **Primary DNS:** CoreDNS (Flexible, plugin-based DNS server)
- **Ad-Filtering:** Pi-hole (Network-wide ad and tracker blocking)

## 🛠️ Management & Automation
- **Automation:** Shell Scripts (Bash) for initialization and health checks
- **Task Runner:** Makefile (Standardized management commands)
- **State Management:** Docker Volumes (Persistence for Pi-hole data and logs)
