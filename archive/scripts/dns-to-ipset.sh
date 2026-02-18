#!/bin/bash
# =============================================================================
# DNS to IPSet Resolution Script
# =============================================================================
# This script resolves streaming service domains to IPs and adds them to
# the appropriate IPSet for policy-based routing.
#
# Runs periodically via cron (every 5 minutes recommended)
# =============================================================================

set -e

# =============================================================================
# Configuration
# =============================================================================
UK_DOMAINS_FILE="/config/domains/uk-domains.txt"
FR_DOMAINS_FILE="/config/domains/fr-domains.txt"

UK_IPSET="uk_ips"
FR_IPSET="fr_ips"

DNS_SERVER="172.30.0.2"  # CoreDNS
TIMEOUT=2
MAX_RETRIES=3

LOG_FILE="/config/logs/dns-resolution.log"
VERBOSE=${VERBOSE:-1}

# =============================================================================
# Logging Functions
# =============================================================================
log() {
    local msg="[$(date '+%Y-%m-%d %H:%M:%S')] $1"
    echo "$msg"
    echo "$msg" >> "$LOG_FILE" 2>/dev/null || true
}

log_verbose() {
    if [ "$VERBOSE" = "1" ]; then
        echo "$1"
    fi
}

# =============================================================================
# DNS Resolution Function
# =============================================================================
resolve_domain() {
    local domain="$1"
    local retries=0
    local result=""
    
    while [ $retries -lt $MAX_RETRIES ]; do
        # Use dig for DNS resolution, filter for IPv4 addresses only
        result=$(dig +short +time=$TIMEOUT "$domain" @"$DNS_SERVER" 2>/dev/null | \
                grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | head -10)
        
        if [ -n "$result" ]; then
            echo "$result"
            return 0
        fi
        
        retries=$((retries + 1))
        sleep 0.5
    done
    
    return 1
}

# =============================================================================
# IPSet Update Function
# =============================================================================
add_to_ipset() {
    local ip="$1"
    local ipset_name="$2"
    
    # Validate IP address format
    if echo "$ip" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
        # Skip private/local IPs
        if echo "$ip" | grep -qE '^(10\.|172\.(1[6-9]|2[0-9]|3[01])\.|192\.168\.|127\.)'; then
            log_verbose "  ⊘ Skipping private IP: $ip"
            return 1
        fi
        
        # Add to ipset (with -exist flag to avoid errors on duplicates)
        ipset add "$ipset_name" "$ip" timeout 86400 -exist 2>/dev/null
        return 0
    fi
    return 1
}

# =============================================================================
# Process Domain List
# =============================================================================
process_domain_list() {
    local domain_file="$1"
    local ipset_name="$2"
    local region_name="$3"
    
    if [ ! -f "$domain_file" ]; then
        log "⚠️  Domain file not found: $domain_file"
        return 1
    fi
    
    log "🔍 Processing $region_name domains..."
    
    local total_domains=0
    local resolved_domains=0
    local total_ips=0
    
    # Read domain list (skip comments and empty lines)
    while IFS= read -r domain || [ -n "$domain" ]; do
        # Skip comments and empty lines
        domain=$(echo "$domain" | sed 's/#.*//' | xargs)
        [ -z "$domain" ] && continue
        
        total_domains=$((total_domains + 1))
        
        log_verbose "  🔎 Resolving: $domain"
        
        # Resolve domain to IPs
        if ips=$(resolve_domain "$domain"); then
            local domain_ip_count=0
            
            # Add each IP to the IPSet
            while IFS= read -r ip; do
                if add_to_ipset "$ip" "$ipset_name"; then
                    log_verbose "    ✓ Added: $ip"
                    domain_ip_count=$((domain_ip_count + 1))
                    total_ips=$((total_ips + 1))
                fi
            done <<< "$ips"
            
            if [ $domain_ip_count -gt 0 ]; then
                resolved_domains=$((resolved_domains + 1))
            fi
        else
            log_verbose "    ✗ Failed to resolve: $domain"
        fi
    done < "$domain_file"
    
    log "✅ $region_name: $resolved_domains/$total_domains domains resolved, $total_ips IPs added to $ipset_name"
    
    return 0
}

# =============================================================================
# Main Execution
# =============================================================================
main() {
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "🚀 Starting DNS to IPSet resolution"
    
    # Create log directory
    mkdir -p "$(dirname "$LOG_FILE")"
    
    # Check if ipset is available
    if ! command -v ipset &> /dev/null; then
        log "❌ ERROR: ipset command not found"
        exit 1
    fi
    
    # Check if IPSets exist, create if they don't
    if ! ipset list "$UK_IPSET" &> /dev/null; then
        log "📦 Creating $UK_IPSET IPSet..."
        ipset create "$UK_IPSET" hash:ip timeout 86400 maxelem 10000
    fi
    
    if ! ipset list "$FR_IPSET" &> /dev/null; then
        log "📦 Creating $FR_IPSET IPSet..."
        ipset create "$FR_IPSET" hash:ip timeout 86400 maxelem 10000
    fi
    
    # Process UK domains
    process_domain_list "$UK_DOMAINS_FILE" "$UK_IPSET" "UK"
    
    # Process French domains
    process_domain_list "$FR_DOMAINS_FILE" "$FR_IPSET" "France"
    
    # Summary
    log ""
    log "📊 IPSet Statistics:"
    uk_count=$(ipset list "$UK_IPSET" 2>/dev/null | grep -c "^[0-9]" || echo "0")
    fr_count=$(ipset list "$FR_IPSET" 2>/dev/null | grep -c "^[0-9]" || echo "0")
    log "  • $UK_IPSET: $uk_count entries"
    log "  • $FR_IPSET: $fr_count entries"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    # Save IPSets to file (for persistence)
    ipset save "$UK_IPSET" > /config/ipsets/uk_ips.save 2>/dev/null || true
    ipset save "$FR_IPSET" > /config/ipsets/fr_ips.save 2>/dev/null || true
}

# =============================================================================
# Execute
# =============================================================================
main "$@"

