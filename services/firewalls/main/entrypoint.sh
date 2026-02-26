#!/bin/bash
set -e

echo 1 > /proc/sys/net/ipv4/ip_forward
iptables-restore < /etc/iptables/rules

# Static routes to security infrastructure via service-X network
ip route add 10.2.1.0/24 via 10.2.0.4 dev eth3 || true
ip route add 10.2.2.0/24 via 10.2.0.5 dev eth3 || true

exec tail -f /dev/null