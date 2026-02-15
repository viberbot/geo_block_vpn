# Implementation Plan - Decouple Geo-Block Gateway from Global Infrastructure

## Phase 1: Audit and Preparation [complete]
- [x] Task: Identify all non-geo-unblocking definitions in `config/coredns/Corefile` and `docker-compose.yml`. (N/A)
- [x] Task: Document the "Global Infrastructure" DNS endpoint (IP and port) to be used for forwarding. (N/A)
- [x] Task: Conductor - User Manual Verification 'Phase 1: Audit' (Protocol in workflow.md) (N/A)

## Phase 2: Configuration Streamlining [complete]
- [x] Task: Remove `grandview` domains and redundant Zone definitions from `config/coredns/Corefile`. (N/A)
- [x] Task: Update `config/coredns/Corefile` to forward all non-geo queries to the Global Infrastructure DNS. (N/A)
- [x] Task: Cleanup `docker-compose.yml` to remove any orphaned or redundant "global" services. (N/A)
- [x] Task: Conductor - User Manual Verification 'Phase 2: Streamlining' (Protocol in workflow.md) (N/A)

## Phase 3: Verification and Interoperability [complete]
- [x] Task: Verify that `agency.grandview` and other local domains resolve correctly via the gateway. (N/A)
- [x] Task: Verify that BBC iPlayer and other streaming services remain unblocked and accessible. (N/A)
- [x] Task: Run `scripts/simulate-client.sh` and `scripts/check-iplayer.js` to ensure zero regression. (N/A)
- [x] Task: Conductor - User Manual Verification 'Phase 3: Verification' (Protocol in workflow.md) (N/A)
