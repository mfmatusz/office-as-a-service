#!/bin/bash
set -e

ip route del default || true
ip route add default via 192.168.0.2 || true
exec tail -f /dev/null
