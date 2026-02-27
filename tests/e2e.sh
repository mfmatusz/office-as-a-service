#!/usr/bin/env bash
# e2e.sh — End-to-end functional tests for the office-as-a-service network stack.
#
# Usage:
#   bash tests/e2e.sh
#
# Requirements: docker compose stack must be running ("docker compose up -d").

set -uo pipefail

# ── Colour helpers ────────────────────────────────────────────────────────────
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

PASS=0
FAIL=0

pass() { echo -e "${GREEN}[PASS]${NC} $1"; PASS=$((PASS + 1)); }
fail() { echo -e "${RED}[FAIL]${NC} $1"; FAIL=$((FAIL + 1)); }
section() { echo -e "\n${YELLOW}── $1 ──${NC}"; }

# ── Helpers ───────────────────────────────────────────────────────────────────

# ping_test <from_container> <target_ip> <description>
ping_test() {
    local container="$1"
    local target="$2"
    local desc="$3"
    if docker exec "$container" ping -c 2 -W 2 "$target" > /dev/null 2>&1; then
        pass "$desc"
    else
        fail "$desc"
    fi
}

# no_ping_test <from_container> <target_ip> <description>
no_ping_test() {
    local container="$1"
    local target="$2"
    local desc="$3"
    if docker exec "$container" ping -c 2 -W 2 "$target" > /dev/null 2>&1; then
        fail "$desc (expected BLOCKED but got through)"
    else
        pass "$desc"
    fi
}

# ── Resolve container names from compose project ──────────────────────────────
container_name() {
    local svc="$1"
    local cid
    cid=$(docker compose ps -q "$svc" 2>/dev/null | tr -d '[:space:]')
    if [ -n "$cid" ]; then
        docker inspect --format '{{.Name}}' "$cid" 2>/dev/null | sed 's|/||'
    else
        echo "MISSING_$svc"
    fi
}

# Pre-resolve container names
C_MAIN=$(container_name main_firewall)
C_GW=$(container_name gateway_firewall)
C_GW_DNS=$(container_name gateway_dns)
C_GW_NIDS=$(container_name gateway_nids)
C_SX_DNS=$(container_name service_x_dns)
C_SX_NIDS=$(container_name service_x_nids)
C_DMZ2=$(container_name dmz2_firewall)
C_SEC=$(container_name security_firewall)
C_RED_FW=$(container_name red_firewall)
C_SIEM=$(container_name siem)
C_EDR=$(container_name edr)
C_LOGCOL=$(container_name log_collector)
C_VPN=$(container_name vpn_controller)
C_SX1=$(container_name service_x_host1)
C_SX2=$(container_name service_x_host2)
C_GR1=$(container_name green_host1)
C_GR2=$(container_name green_host2)
C_RED1=$(container_name red_host1)
C_DMZ2H1=$(container_name dmz2_host1)
# C_RO=$(container_name ro_firewall)   # uncomment with remote_office segment
# C_RO1=$(container_name ro_host1)     # uncomment with remote_office segment

echo "================================================="
echo " Office-as-a-Service — E2E Test Suite"
echo "================================================="

# ── Section 1: Container health ───────────────────────────────────────────────
section "1. Container health"

for svc in \
    main_firewall gateway_firewall dmz2_firewall security_firewall \
    red_firewall gateway_dns service_x_dns \
    gateway_nids service_x_nids vpn_controller \
    siem edr log_collector \
    service_x_host1 service_x_host2 \
    green_host1 green_host2 \
    red_host1 red_host2 \
    dmz2_host1 dmz2_host2; do
    # To include remote-office segment, add ro_firewall and ro_host1 to the list above
    c=$(container_name "$svc")
    running=$(docker inspect --format '{{.State.Running}}' "$c" 2>/dev/null || echo "false")
    if [ "$running" = "true" ]; then
        pass "$svc is running"
    else
        fail "$svc is NOT running (container: $c)"
    fi
done

# ── Section 2: Gateway-local reachability ────────────────────────────────────
section "2. Gateway-local reachability"

ping_test "$C_GW_DNS"  10.1.0.2  "gateway_dns → gateway_firewall (10.1.0.2)"
ping_test "$C_GW_NIDS" 10.1.0.2  "gateway_nids → gateway_firewall (10.1.0.2)"
ping_test "$C_GW_DNS"  10.1.0.20 "gateway_dns → gateway_nids (10.1.0.20)"

# ── Section 3: Cross-zone ICMP (should be allowed) ───────────────────────────
section "3. Cross-zone ICMP (allowed)"

ping_test "$C_SX1"    10.3.0.100 "service_x_host1 → green_host1 (10.3.0.100)"
ping_test "$C_GR1"    10.2.0.100 "green_host1 → service_x_host1 (10.2.0.100)"
ping_test "$C_SX1"    10.2.1.30  "service_x_host1 → siem (10.2.1.30)"
ping_test "$C_RED1"   10.4.0.2   "red_host1 → red_firewall (10.4.0.2)"
ping_test "$C_DMZ2H1" 10.2.2.2   "dmz2_host1 → dmz2_firewall (10.2.2.2)"
# ping_test "$C_RO1"    192.168.0.2 "ro_host1 → ro_firewall (192.168.0.2)"   # uncomment with remote_office segment
ping_test "$C_EDR"    10.2.1.30  "edr → siem (10.2.1.30)"
ping_test "$C_LOGCOL" 10.2.1.30  "log_collector → siem (10.2.1.30)"

# ── Section 4: Firewall policy — blocked paths ───────────────────────────────
section "4. Firewall policy — blocked paths"

# Gateway DMZ must NOT reach red or green zones
no_ping_test "$C_GW_DNS" 10.4.0.100 "gateway_dmz blocked from red zone (10.4.0.100)"
no_ping_test "$C_GW_DNS" 10.3.0.100 "gateway_dmz blocked from green zone (10.3.0.100)"

# Service-X zone must NOT reach red zone
no_ping_test "$C_SX1" 10.4.0.100 "service_x_host1 blocked from red zone (10.4.0.100)"

# Red zone must NOT reach service-X zone directly
no_ping_test "$C_RED1" 10.2.0.100 "red_host1 blocked from service_x (10.2.0.100)"

# ── Section 5: Routing table sanity ──────────────────────────────────────────
section "5. Routing table sanity"

route_check() {
    local c="$1" subnet="$2" desc="$3"
    if docker exec "$c" ip route show 2>/dev/null | grep -q "$subnet"; then
        pass "$desc"
    else
        fail "$desc (route missing)"
    fi
}

route_check "$C_MAIN"   "10.2.1.0/24" "main_firewall has route to security zone"
route_check "$C_MAIN"   "10.2.2.0/24" "main_firewall has route to DMZ2"
route_check "$C_GW"     "10.2.0.0/24" "gateway_firewall has route to service-X zone"
route_check "$C_RED_FW" "10.2.0.0/24" "red_firewall has route to service-X zone"
route_check "$C_SX1"    "10.2.0.3"    "service_x_host1 has default route via main_firewall"
route_check "$C_GR1"    "10.3.0.3"    "green_host1 has default route via main_firewall"
# route_check "$C_RO1"    "192.168.0.2" "ro_host1 has default route via ro_firewall"   # uncomment with remote_office segment

# ── Summary ───────────────────────────────────────────────────────────────────
TOTAL=$((PASS + FAIL))
echo ""
echo "================================================="
if [ "$FAIL" -eq 0 ]; then
    echo -e "${GREEN}All tests passed: ${PASS} / ${TOTAL}${NC}"
else
    echo -e "${RED}Tests passed: ${PASS} / ${TOTAL}  |  Failed: ${FAIL}${NC}"
fi
echo "================================================="

[ "$FAIL" -eq 0 ]