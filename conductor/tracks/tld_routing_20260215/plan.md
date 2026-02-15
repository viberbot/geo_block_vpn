# Implementation Plan - TLD-Based Regional Routing

This plan outlines the steps to implement automatic TLD-based routing for `.fr`, `.uk`, and `.co.uk` domains using CoreDNS and SNI Proxy.

## Phase 1: CoreDNS Configuration Enhancement
Goal: Configure CoreDNS to redirect all queries for specified TLDs to the SNI proxy.

- [~] Task: Create a test script to verify current DNS resolution for TLDs.
- [ ] Task: Implement TLD-based redirection in `config/coredns/Corefile`.
    - [ ] Add `template` rules for `.fr`, `.uk`, and `.co.uk` to point to `192.168.68.60`.
- [ ] Task: Verify TLD redirection using the test script.
- [ ] Task: Conductor - User Manual Verification 'Phase 1: CoreDNS' (Protocol in workflow.md)

## Phase 2: SNI Proxy Routing Update
Goal: Update SNI Proxy to handle regional routing for the new TLD-based traffic.

- [ ] Task: Create a test script to simulate regional routing via SNI Proxy.
- [ ] Task: Update `config/sniproxy.conf` with TLD-based table entries.
    - [ ] Add regex matching for `.fr` to the French backend.
    - [ ] Add regex matching for `.uk` and `.co.uk` to the UK backend.
- [ ] Task: Verify SNI routing using the test script and container logs.
- [ ] Task: Conductor - User Manual Verification 'Phase 2: SNI Proxy' (Protocol in workflow.md)

## Phase 3: System Integration & Integrity
Goal: Ensure the entire flow works from DNS to VPN and doesn't break existing functionality.

- [ ] Task: Run existing integration tests (`scripts/test-geoblocking.sh`, etc.) to ensure no regressions.
- [ ] Task: Verify end-to-end routing for a random `.fr` and `.uk` domain.
- [ ] Task: Conductor - User Manual Verification 'Phase 3: Integration' (Protocol in workflow.md)
