#!/bin/bash
set -e

echo 1 > /proc/sys/net/ipv4/ip_forward
iptables-restore < /etc/iptables/rules

ip route del default || true
ip route add default via 10.2.2.2 || true
ip route add 10.2.1.0/24 via 10.2.0.4 dev eth1 || true
ip route add 10.4.0.0/24 via 10.2.0.3 dev eth1 || true
ip route add 10.1.0.0/24 via 10.2.0.3 dev eth1 || true
ip route add 10.3.0.0/24 via 10.2.0.3 dev eth1 || true

exec tail -f /dev/null