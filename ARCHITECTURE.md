# 🏗️ Architecture Deep Dive

Complete technical documentation of the SNI Proxy Dispatcher architecture.

---

## System Overview

This system uses an **SNI Proxy Dispatcher** model to route geo-blocked traffic through regional VPN sidecars.

### Key Components:
- **proxy-master**: The main entry point (Dispatcher). It inspects the SNI (Server Name Indication) of incoming TLS handshakes and forwards them to the appropriate regional proxy.
- **Gluetun Sidecars (gluetun-uk, gluetun-fr)**: VPN containers that maintain a NordVPN WireGuard (NordLynx) connection.
- **Regional Proxies (proxy-uk, proxy-fr)**: SNI Proxy instances running inside the network namespace of their respective Gluetun containers, ensuring all their traffic exits through the VPN.
- **CoreDNS**: Configured to point geo-blocked domains to the `proxy-master`.

### Design Philosophy
1. **Transparent**: No SSL termination. The proxy only sees the hostname, not the encrypted content.
2. **Simplified Routing**: No complex IPTables marking or IPSets. Routing is based on hostnames.
3. **Containerized Isolation**: Each region is isolated in its own VPN container.

---

## Network Architecture

### Network Diagram

```mermaid
graph TB
    subgraph Internet
        BBC[BBC UK Servers]
        Disney[Disney+ FR Servers]
        General[General Internet]
    end

    subgraph "Docker Network (vtuneemu_local_net)"
        direction TB
        
        Master["proxy-master (Dispatcher)<br/>172.20.0.120"]
        
        subgraph "UK Region (Gluetun Stack)"
            GluetunUK["gluetun-uk (NordVPN UK)<br/>172.20.0.110"]
            ProxyUK["proxy-uk (SNI Proxy)"]
        end

        subgraph "FR Region (Gluetun Stack)"
            GluetunFR["gluetun-fr (NordVPN FR)<br/>172.20.0.111"]
            ProxyFR["proxy-fr (SNI Proxy)"]
        end
        
        CoreDNS["CoreDNS<br/>172.20.0.2"]
    end

    subgraph "Clients"
        Device["Client Device<br/>(TV, Phone, Laptop)"]
    end

    %% Client DNS Flow
    Device -- "DNS Query" --> CoreDNS
    CoreDNS -- "Redirect blocked domains to 172.20.0.120" --> Device

    %% Client Traffic Flow
    Device -- "HTTPS (TLS) to 172.20.0.120" --> Master

    %% Dispatching Logic
    Master -- "*.uk -> proxy-uk" --> ProxyUK
    Master -- "*.fr -> proxy-fr" --> ProxyFR
    
    %% Exit Paths
    ProxyUK -- "Via VPN Tunnel" --> GluetunUK
    ProxyFR -- "Via VPN Tunnel" --> GluetunFR
    
    GluetunUK -- "UK IP" --> BBC
    GluetunFR -- "FR IP" --> Disney
```

---

## Data Flow

### HTTPS Routing Flow

```mermaid
sequenceDiagram
    participant Device as Client Device
    participant DNS as CoreDNS
    participant Master as proxy-master
    participant Sidecar as Regional Proxy (Gluetun)
    participant Target as Streaming Service

    Note over Device, Target: Step 1: DNS Resolution
    Device->>DNS: Resolve bbc.co.uk
    DNS-->>Device: Result: 172.20.0.120 (proxy-master)

    Note over Device, Target: Step 2: TLS Handshake (SNI)
    Device->>Master: ClientHello (SNI: bbc.co.uk)
    
    Note over Master: Inspection
    Master->>Master: Match "bbc.co.uk" to table "passthrough"
    Master->>Master: Target = gluetun-uk:443

    Note over Master, Sidecar: Step 3: Forwarding
    Master->>Sidecar: Forward encrypted TCP stream
    
    Note over Sidecar, Target: Step 4: VPN Exit
    Sidecar->>Target: Forward to bbc.co.uk via VPN tunnel
    Target-->>Sidecar: Encrypted Response
    Sidecar-->>Master: Return stream
    Master-->>Device: Return stream
```

---

## Component Details

### 1. proxy-master (Dispatcher)
- **Image**: Alpine-based with `sniproxy`.
- **Role**: Entry point for all geo-blocked traffic.
- **Configuration**: Uses a regex-based table to map domains to regional gluetun containers.
- **Port**: Listens on 443 (TLS).

### 2. Gluetun (VPN Sidecars)
- **Image**: `qmcgaw/gluetun`.
- **Role**: Maintains the VPN tunnel (NordVPN/WireGuard).
- **Features**: Kill switch, built-in DNS protection.

### 3. Regional Proxies
- **Role**: Simple SNI Proxy that forwards everything to the resolved internet IP.
- **Network Mode**: Uses the Gluetun container's network stack (`network_mode: "service:gluetun-xx"`), forcing all traffic through the VPN.

---

## Security & Performance

- **Encryption**: End-to-end TLS is maintained. `proxy-master` does NOT decrypt traffic.
- **Latency**: Minimal overhead from SNI inspection.
- **Privacy**: No logs of user traffic content.

---

## Scalability

### Adding a New Region
1. Add a new `gluetun-xx` service in `docker-compose.yml`.
2. Add a corresponding `proxy-xx` service using the new gluetun's network.
3. Update `proxy-master` configuration to route new domains/TLDs to the new proxy.
4. Update CoreDNS to redirect domains for the new region.