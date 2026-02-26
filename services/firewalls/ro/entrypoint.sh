#!/bin/bash
set -e

echo 1 > /proc/sys/net/ipv4/ip_forward
iptables-restore < /etc/iptables/rules

# Generate IPSec secrets from environment variable
echo "192.168.0.2 10.1.0.2 : PSK \"${IPSEC_PSK}\"" > /etc/ipsec.secrets
chmod 600 /etc/ipsec.secrets
ipsec start

ip route del default || true
ip route add default via 192.168.0.2 || true
ip route add 10.1.0.0/24 via 192.168.0.2 || true

exec tail -f /dev/null