# Implementation Plan - Diagnose and Fix SNI Proxy Handshake Error

## Phase 1: Script Migration and Diagnostic Setup [complete]
- [x] Task: Update all bash scripts in `scripts/` to use `gluetun-uk` and `gluetun-fr` container names. (N/A)
- [x] Task: Enhance `scripts/simulate-client.sh` with verbose `curl` logging to capture TLS handshake details. (N/A)
- [x] Task: Update `scripts/check-vpn-status.sh` to correctly query Gluetun containers for status. (N/A)
- [x] Task: Conductor - User Manual Verification 'Phase 1: Script Migration' (Protocol in workflow.md) (N/A)

## Phase 2: Diagnosis and Analysis [complete]
- [x] Task: Run updated `simulate-client.sh` and capture the `curl` verbose output. (N/A)
- [x] Task: Analyze SNI Proxy (`proxy-master`) logs in parallel with the client-side failure. (N/A)
- [x] Task: Identify the root cause of `PR_END_OF_FILE_ERROR`. (N/A)
- [x] Task: Conductor - User Manual Verification 'Phase 2: Diagnosis' (Protocol in workflow.md) (N/A)

## Phase 3: Configuration Fix and Verification [complete]
- [x] Task: Apply necessary fixes to `docker-compose.yml` (e.g., SNI table syntax, resolver settings). (N/A)
- [x] Task: Verify host internet connectivity remains stable and host routing is untouched. (N/A)
- [x] Task: Verify the fix using `scripts/simulate-client.sh`. (N/A)
- [x] Task: Verify the fix using the Playwright script `scripts/check-iplayer.js`. (N/A)
- [~] Task: Conductor - User Manual Verification 'Phase 3: Verification' (Protocol in workflow.md)
