# 🏗️ Architecture Deep Dive

Complete technical documentation of the VPN routing gateway architecture.

---

## Table of Contents

1. [System Overview](#system-overview)
2. [Network Architecture](#network-architecture)
3. [Routing Mechanism](#routing-mechanism)
4. [Data Flow](#data-flow)
5. [Component Details](#component-details)
6. [Security Design](#security-design)
7. [Performance](#performance)
8. [Scalability](#scalability)

---

## System Overview

This is a **policy-based routing system** that uses:
- **WireGuard** for secure client connectivity
- **NordVPN** containers for regional VPN endpoints
- **IPSet** for dynamic IP lists
- **IPTables** for packet marking and NAT
- **Policy Routing** for route selection
- **CoreDNS/Pi-hole** for DNS resolution and ad blocking

### Design Philosophy

1. **Transparent**: No SSL termination, no proxy detection
2. **Efficient**: Only geo-blocked traffic uses VPN
3. **Centralized**: One place to manage all routing
4. **Scalable**: Easy to add regions and devices
5. **Secure**: Encrypted tunnels, no DNS leaks

---

## Network Architecture

### Network Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                        Internet                                  │
│                                                                  │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐                 │
│  │ BBC UK   │    │Disney+ FR│    │ Netflix  │                 │
│  │Servers   │    │ Servers  │    │ Servers  │                 │
│  └────▲─────┘    └────▲─────┘    └────▲─────┘                 │
└───────┼───────────────┼───────────────┼─────────────────────────┘
        │               │               │
        │ 194.156.*.*   │ 45.141.*.*    │ Your IP
        │ (UK IP)       │ (FR IP)       │ (Direct)
        │               │               │
  ┌─────┴──────┐  ┌────┴──────┐       │
  │ NordVPN UK │  │NordVPN FR │       │
  │172.20.0.10 │  │172.20.0.11│       │
  └─────▲──────┘  └────▲──────┘       │
        │              │               │
        └──────┬───────┘               │
               │                       │
        ┌──────┴───────────────────────┴──────┐
        │   WireGuard VPN Gateway             │
        │   172.20.0.20 / 10.13.13.1          │
        │                                     │
        │   ┌─────────────────────────┐      │
        │   │ Routing Engine          │      │
        │   │ ├─ iptables (marking)   │      │
        │   │ ├─ ipset (IP lists)     │      │
        │   │ ├─ policy routing       │      │
        │   │ └─ NAT/masquerading     │      │
        │   └─────────────────────────┘      │
        └──────▲──────────────▲────────────────┘
               │              │
        ┌──────┴──────┐  ┌────┴──────┐
        │   Your TV   │  │ Your Phone│
        │ 10.13.13.2  │  │ 10.13.13.3│
        │             │  │           │
        │ WireGuard   │  │ WireGuard │
        │   Client    │  │   Client  │
        └─────────────┘  └───────────┘
```

### IP Address Plan

#### Docker Network (`local_net`)
```
Subnet: 172.20.0.0/16
Gateway: 172.20.0.1

Service IPs:
- CoreDNS:          172.20.0.2
- Pi-hole:          172.20.0.8
- NordVPN UK:       172.20.0.10
- NordVPN France:   172.20.0.11
- WireGuard GW:     172.20.0.20

Available: 172.20.0.12-254 (for additional regions)
```

#### VPN Tunnel Network
```
Subnet: 10.13.13.0/24
Gateway: 10.13.13.1 (WireGuard interface)

Client IPs (auto-assigned):
- Client 1: 10.13.13.2
- Client 2: 10.13.13.3
- Client 3: 10.13.13.4
- ...
- Client N: 10.13.13.N+1

Maximum clients: 253
```

---

## Routing Mechanism

### Overview

The routing system uses **policy-based routing** with packet marking:

1. **Packet arrives** at WireGuard gateway
2. **Destination IP checked** against IPSets
3. **Packet marked** based on match
4. **Policy routing** selects routing table based on mark
5. **Route applied** (UK VPN, FR VPN, or direct)

### Routing Tables

```bash
# Main routing table (default)
Table: main (ID: 254)
Purpose: Default routes (direct to internet)

# UK VPN routing table
Table: uk_vpn (ID: 100)
Route: default via 172.20.0.10 dev eth0

# France VPN routing table
Table: fr_vpn (ID: 101)
Route: default via 172.20.0.11 dev eth0
```

Configuration file: `/etc/iproute2/rt_tables`
```
100 uk_vpn
101 fr_vpn
```

### Policy Routing Rules

```bash
# Priority 100: UK marked packets
ip rule add fwmark 0x1 table uk_vpn priority 100

# Priority 101: France marked packets
ip rule add fwmark 0x2 table fr_vpn priority 101

# Priority 32766: Default (unmarked packets)
# Uses main table (direct to internet)
```

View with:
```bash
ip rule show
```

### IPSets (Dynamic IP Lists)

**UK IPSet:**
```bash
Name: uk_ips
Type: hash:ip
Timeout: 86400 seconds (24 hours)
Max entries: 10000

Example entries:
151.101.192.81  (bbc.co.uk)
151.101.64.81   (bbc.co.uk)
212.58.244.70   (bbc.co.uk)
23.61.186.141   (itv.com)
```

**France IPSet:**
```bash
Name: fr_ips
Type: hash:ip
Timeout: 86400 seconds
Max entries: 10000

Example entries:
185.123.123.123 (france.tv)
198.18.0.1      (disneyplus.com)
195.6.90.1      (tf1.fr)
```

Entries automatically expire after 24h and are refreshed via DNS resolution every 5 minutes.

### IPTables Rules

**Mangle Table (Packet Marking):**
```bash
# Chain: PREROUTING

# Rule 1: Mark UK-bound packets
iptables -t mangle -A PREROUTING \
  -m set --match-set uk_ips dst \
  -j MARK --set-mark 0x1

# Rule 2: Mark FR-bound packets
iptables -t mangle -A PREROUTING \
  -m set --match-set fr_ips dst \
  -j MARK --set-mark 0x2
```

**NAT Table (Masquerading):**
```bash
# Chain: POSTROUTING

# Rule 1: Masquerade VPN clients
iptables -t nat -A POSTROUTING \
  -s 10.13.13.0/24 \
  -j MASQUERADE

# Rule 2: Masquerade UK VPN traffic
iptables -t nat -A POSTROUTING \
  -o eth0 -d 172.20.0.10 \
  -j MASQUERADE

# Rule 3: Masquerade FR VPN traffic
iptables -t nat -A POSTROUTING \
  -o eth0 -d 172.20.0.11 \
  -j MASQUERADE
```

**Filter Table (Forwarding):**
```bash
# Chain: FORWARD

# Rule 1: Allow WireGuard → Docker network
iptables -A FORWARD -i wg0 -o eth0 -j ACCEPT

# Rule 2: Allow established connections back
iptables -A FORWARD \
  -i eth0 -o wg0 \
  -m state --state RELATED,ESTABLISHED \
  -j ACCEPT

# Rule 3: Allow Docker internal
iptables -A FORWARD \
  -s 172.20.0.0/16 \
  -d 172.20.0.0/16 \
  -j ACCEPT
```

---

## Data Flow

### Flow 1: BBC iPlayer (UK Content)

```
┌─────────────────────────────────────────────────────────────┐
│ Step 1: DNS Resolution                                       │
│ TV (10.13.13.2) → "www.bbc.co.uk"                          │
│                                                             │
│ DNS Query Path:                                             │
│ TV → WireGuard GW → CoreDNS (172.20.0.2) → Pi-hole →       │
│ → Public DNS (1.1.1.1)                                      │
│                                                             │
│ Result: www.bbc.co.uk = 151.101.192.81                     │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 2: DNS-to-IPSet Update (background cron)               │
│ Script: /scripts/dns-to-ipset.sh                           │
│                                                             │
│ Every 5 minutes:                                            │
│ - Resolve all domains in uk-domains.txt                    │
│ - Add IPs to uk_ips IPSet                                  │
│                                                             │
│ Result: 151.101.192.81 ∈ uk_ips                            │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 3: HTTP Request                                         │
│ TV → "GET https://www.bbc.co.uk/iplayer"                   │
│                                                             │
│ Packet Details:                                             │
│ - Source: 10.13.13.2 (TV)                                  │
│ - Destination: 151.101.192.81:443 (BBC)                    │
│ - Protocol: TCP                                             │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 4: WireGuard Gateway - Packet Reception                │
│ Interface: wg0 (10.13.13.1)                                │
│                                                             │
│ Decrypts WireGuard packet                                   │
│ Inner packet: 10.13.13.2 → 151.101.192.81:443             │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 5: IPTables Mangle - Packet Inspection                 │
│ Table: mangle                                               │
│ Chain: PREROUTING                                           │
│                                                             │
│ Check: Is 151.101.192.81 in uk_ips?                        │
│ Result: YES ✓                                               │
│                                                             │
│ Action: MARK --set-mark 0x1                                 │
│ Packet now has: fwmark = 0x1                                │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 6: Policy Routing - Route Selection                    │
│ Kernel checks: ip rule show                                 │
│                                                             │
│ Rule match: fwmark 0x1 → table uk_vpn (priority 100)       │
│                                                             │
│ Lookup table uk_vpn:                                        │
│   default via 172.20.0.10 dev eth0                         │
│                                                             │
│ Decision: Route through 172.20.0.10 (NordVPN UK)           │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 7: IPTables NAT - Source NAT                          │
│ Table: nat                                                  │
│ Chain: POSTROUTING                                          │
│                                                             │
│ Rule: -s 10.13.13.0/24 -j MASQUERADE                       │
│                                                             │
│ Before: 10.13.13.2 → 151.101.192.81                       │
│ After:  172.20.0.20 → 151.101.192.81                      │
│ (Gateway's IP on Docker network)                           │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 8: Forward to NordVPN UK Container                     │
│ Gateway sends packet to: 172.20.0.10                       │
│                                                             │
│ Docker network routing: eth0 → 172.20.0.10                │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 9: NordVPN UK Container                                │
│ Container IP: 172.20.0.10                                  │
│ VPN Status: Connected to uk2145.nordvpn.com                │
│                                                             │
│ Actions:                                                    │
│ 1. Receives packet from gateway                            │
│ 2. Encrypts with NordLynx (WireGuard)                     │
│ 3. Sends through VPN tunnel                                │
│                                                             │
│ Exit IP: 194.156.224.55 (UK)                               │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 10: Internet                                           │
│ Request appears to originate from:                          │
│ Source IP: 194.156.224.55 (UK)                             │
│ Destination: 151.101.192.81 (BBC)                          │
│                                                             │
│ BBC Server checks: "Request from UK IP ✓"                  │
│ Response: HTTP 200 OK + iPlayer content                    │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 11: Response Path (reverse)                            │
│ BBC → NordVPN UK → Gateway → TV                            │
│                                                             │
│ Connection tracking ensures return path                     │
│ TV receives: Full BBC iPlayer access ✓                     │
└─────────────────────────────────────────────────────────────┘
```

### Flow 2: Netflix (Direct Connection)

```
┌─────────────────────────────────────────────────────────────┐
│ Step 1: DNS Resolution                                       │
│ TV → "www.netflix.com"                                      │
│ Result: 52.84.219.33                                        │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 2: HTTP Request                                         │
│ TV → "GET https://www.netflix.com"                         │
│ Packet: 10.13.13.2 → 52.84.219.33:443                     │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 3: IPTables Mangle - Packet Inspection                 │
│ Check: Is 52.84.219.33 in uk_ips? NO                       │
│ Check: Is 52.84.219.33 in fr_ips? NO                       │
│                                                             │
│ Result: Packet NOT marked (fwmark = 0)                     │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 4: Policy Routing - Default Route                      │
│ Kernel checks: ip rule show                                 │
│                                                             │
│ No fwmark match → Use default rule (priority 32766)        │
│ Lookup table: main                                          │
│                                                             │
│ Decision: Direct to internet (NO VPN)                       │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 5: NAT and Direct Routing                             │
│ Source NAT: 10.13.13.2 → Host's public IP                 │
│ Route: Direct via host gateway                              │
│                                                             │
│ NO VPN overhead                                             │
│ Maximum speed ✓                                             │
└─────────────────────────────────────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────────────────────────────┐
│ Step 6: Internet                                            │
│ Request from your real public IP                           │
│ Netflix: Normal access, full speed                          │
│                                                             │
│ Response: Netflix content (direct, fast)                    │
└─────────────────────────────────────────────────────────────┘
```

---

## Component Details

### 1. WireGuard Gateway Container

**Image**: `lscr.io/linuxserver/wireguard:latest`

**Capabilities**:
- `NET_ADMIN` - Network configuration
- `SYS_MODULE` - Load kernel modules

**Key Functions**:
1. WireGuard VPN server
2. Routing engine
3. Packet inspection/marking
4. NAT/masquerading
5. DNS-to-IPSet resolution (cron)

**Network Interfaces**:
- `wg0`: WireGuard interface (10.13.13.1)
- `eth0`: Docker network interface (172.20.0.20)

**Configuration**:
- Server config: `/config/wg0.conf`
- Peer configs: `/config/peer_*/`
- Scripts: `/scripts/`

---

### 2. NordVPN Containers

**Image**: `ghcr.io/bubuntux/nordvpn:latest`

**Technology**: NordLynx (WireGuard-based)

**Features**:
- Kill switch (traffic drops if VPN disconnects)
- CyberSec (ad blocking at VPN level)
- Automatic reconnection
- Server selection

**Environment Variables**:
```yaml
TOKEN: NordVPN access token
CONNECT: Country name (e.g., "United_Kingdom")
TECHNOLOGY: NordLynx (WireGuard) or OpenVPN
NETWORK: Allowed local network (172.20.0.0/16)
DNS: DNS server (172.20.0.2)
KILLSWITCH: Enable/disable
```

**Health Check**:
Curls `https://api.ipify.org` every 60s to verify connectivity

---

### 3. CoreDNS

**Image**: `coredns/coredns:latest`

**Purpose**: Primary DNS server

**Configuration** (`Corefile`):
```
. {
    forward . 172.20.0.8 1.1.1.1 8.8.8.8
    cache 3600
    log
    errors
    health :8080
}
```

**Features**:
- Forwards to Pi-hole for ad blocking
- 1-hour caching
- Health check endpoint
- Query logging

---

### 4. Pi-hole

**Image**: `pihole/pihole:latest`

**Purpose**: Ad blocking DNS server

**Features**:
- Block lists (ads, trackers, malware)
- Web interface (port 8080)
- DNS query logging
- Custom blacklists/whitelists
- DHCP server (disabled in our setup)

**Configuration**:
- Primary DNS: 172.20.0.2 (CoreDNS)
- Fallback DNS: 1.1.1.1

**Web Interface**: `http://<host>:8080/admin`

---

## Security Design

### Encryption Layers

**Layer 1: Client ↔ Gateway (WireGuard)**
- Algorithm: ChaCha20-Poly1305
- Key exchange: Noise protocol framework
- Authentication: Public/private key pairs
- Forward secrecy: YES

**Layer 2: Gateway ↔ NordVPN (NordLynx)**
- Algorithm: ChaCha20-Poly1305 (WireGuard)
- Managed by NordVPN
- Exit node encryption

**Layer 3: Gateway/Client ↔ Website (HTTPS)**
- Algorithm: TLS 1.2/1.3
- Certificate validation
- End-to-end encryption

**Result**: Triple encryption for VPN-routed traffic!

### DNS Leak Prevention

All DNS queries flow through gateway:
```
Client → WireGuard Tunnel → CoreDNS → Pi-hole → Public DNS
```

No queries bypass the gateway.

### Kill Switch

If NordVPN disconnects:
- `KILLSWITCH=true` in container
- IPTables DROP rules activated
- No traffic leaks to internet
- Gateway continues serving other regions

### Authentication

**WireGuard**:
- Public/private key pairs (Ed25519)
- No passwords
- Immune to brute force
- Each peer has unique keys

**NordVPN**:
- Access token (not password)
- Rotatable
- Can be revoked instantly

### Network Isolation

- Docker bridge network
- Containers only access needed services
- No direct internet access from gateway
- All traffic routed through VPNs or NAT

---

## Performance

### Latency Analysis

| Path | Hops | Typical Latency |
|------|------|----------------|
| Direct | Your ISP → Website | 10-30ms |
| + WireGuard overhead | +2-5ms | 12-35ms |
| + UK VPN routing | +50-100ms | 60-135ms |
| + FR VPN routing | +60-120ms | 70-155ms |

### Throughput

**Theoretical Maximum**:
- 1 Gbps connection → ~950 Mbps (direct)
- WireGuard overhead: ~5%
- VPN throughput: Limited by NordVPN server (100-500 Mbps typical)

**Real-World**:
- Direct (Netflix): 950 Mbps
- UK VPN (BBC): 200-400 Mbps
- FR VPN (Disney+): 200-400 Mbps

### Resource Usage

**CPU**:
- WireGuard: 10-20% (during active streaming)
- NordVPN: 5-10% each
- DNS: <5%
- Total: ~25-35% (4 core system)

**Memory**:
- WireGuard: 256 MB
- NordVPN UK: 256 MB
- NordVPN FR: 256 MB
- CoreDNS: 128 MB
- Pi-hole: 512 MB
- Total: ~1.4 GB

**Disk**:
- Docker images: ~2 GB
- Configs: ~100 MB
- Logs: ~10-50 MB/day

---

## Scalability

### Adding Devices

**Current limit**: 253 clients (10.13.13.2-254)

**To add**:
```bash
# Edit .env
PEERS=tv,phone,laptop,tablet,newdevice

# Restart
make restart
make qr
```

No limit on simultaneous connections.

### Adding Regions

**Easy to scale**:
1. Add NordVPN container
2. Run `add-region.sh` script
3. Create domain list

**Example** (add Germany, Spain, Italy):
```yaml
nordvpn-de:
  ...
  ipv4_address: 172.20.0.12

nordvpn-es:
  ...
  ipv4_address: 172.20.0.13

nordvpn-it:
  ...
  ipv4_address: 172.20.0.14
```

Available IPs: 172.20.0.12-254 (243 more regions!)

### High Availability

**Failover setup**:
```bash
# Primary UK VPN
ip route add default via 172.20.0.10 metric 10 table uk_vpn

# Backup UK VPN
ip route add default via 172.20.0.13 metric 20 table uk_vpn
```

Automatic failover if primary down.

### Load Balancing

For high traffic, run multiple gateways:
- Gateway 1: Ports 51820
- Gateway 2: Ports 51821
- Distribute peers between gateways

---

## Advanced Topics

### Custom Routes

Add specific IP ranges:
```bash
# Route all traffic to 1.2.3.0/24 through UK VPN
ipset add uk_ips 1.2.3.1
ipset add uk_ips 1.2.3.2
# ... or use hash:net type for ranges
```

### IPv6 Support

Currently IPv4 only. To add IPv6:
1. Create IPv6 IPSets (family inet6)
2. Add ip6tables rules
3. Configure IPv6 routing tables
4. Update WireGuard for IPv6

### Statistics & Analytics

**Packet counters**:
```bash
iptables -t mangle -L -v -n
```

**Connection tracking**:
```bash
conntrack -L
```

**IPSet statistics**:
```bash
ipset list -t
```

Export to Prometheus/Grafana for dashboards.

---

This architecture provides a robust, scalable, and secure solution for geo-unblocking while maintaining performance for non-blocked content.

