#!/bin/bash
set -e

echo 1 > /proc/sys/net/ipv4/ip_forward
iptables-restore < /etc/iptables/rules

# Generate IPSec secrets from environment variable
echo "10.1.0.2 192.168.0.2 : PSK \"${IPSEC_PSK}\"" > /etc/ipsec.secrets
chmod 600 /etc/ipsec.secrets
ipsec start

ip route del default || true
ip route add default via 10.1.0.2 || true
ip route add 192.168.0.0/24 via 10.1.0.2 || true
ip route add 10.2.0.0/24 via 10.1.0.3 || true
ip route add 10.2.1.0/24 via 10.1.0.3 || true
ip route add 10.2.2.0/24 via 10.1.0.3 || true
ip route add 10.3.0.0/24 via 10.1.0.3 || true
ip route add 10.4.0.0/24 via 10.1.0.3 || true

exec tail -f /dev/null