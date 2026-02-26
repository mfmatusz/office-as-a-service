#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.2.0.3 || true
mkdir -p /var/log/suricata
rm -f /var/run/suricata.pid
exec suricata -c /etc/suricata/suricata.yaml -i eth0 --init-errors-fatal