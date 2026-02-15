# Product Guidelines - Geo-Block VPN Gateway

## 🛠️ Engineering Principles
- **Strict Network Isolation:** All container networking MUST be confined to dedicated Docker bridge networks. Modification of host-level routing tables or `iptables` is strictly prohibited to ensure the host machine's internet stability.
- **Fail-Open Strategy:** If a regional VPN endpoint or SNI proxy fails, the system SHOULD fallback to a direct connection. While the geo-blocked content may become inaccessible, this prevents complete service outages for the user.
- **Stateless Configuration:** The system should strive to be as stateless as possible. Any required state (like IP sets) should be easily regeneratable from the source configuration files.

## 📝 Configuration Standards
- **Source-of-Truth Configuration:** Regional unblocking is controlled by simple text files (e.g., `uk-domains.txt`) and automatic TLD-based rules (e.g., .fr, .uk). These are the primary interfaces for users to manage unblocking.
- **Automated Updates:** The system MUST provide a mechanism (e.g., cron or file watchers) to automatically re-sync DNS and routing rules whenever the domain list files are modified.

## 🎨 Operational Guidelines
- **Transparent Logging:** Maintain clear logs for DNS resolution and proxy routing to facilitate rapid troubleshooting of unblocking issues.
- **Non-Intrusive Monitoring:** Provide a way to check VPN health and routing status without requiring interactive shell access to containers.
