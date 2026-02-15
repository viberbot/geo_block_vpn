#!/bin/bash
# Test TLD resolution for the Geo-Block VPN Gateway

CORE_DNS_IP="127.0.0.1" # Assuming we can reach it on localhost for testing or via container name
CORE_DNS_PORT="53"

# If running inside a container or from host, adjust accordingly.
# In this project, CoreDNS is usually mapped to host port 53 or 5353.

echo "Testing DNS resolution for .fr and .uk TLDs..."

test_domain() {
    local domain=$1
    echo -n "Testing $domain: "
    result=$(dig +short @$CORE_DNS_IP -p $CORE_DNS_PORT $domain A)
    if [ -z "$result" ]; then
        echo "FAILED (No response)"
    else
        echo "SUCCESS ($result)"
    fi
}

# Domains that SHOULD be redirected to 192.168.68.60 after implementation
domains=("test.fr" "example.co.uk" "random.uk" "tf1.fr" "bbc.co.uk")

for domain in "${domains[@]}"; do
    test_domain $domain
done
