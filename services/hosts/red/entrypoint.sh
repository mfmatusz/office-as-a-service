#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.4.0.2 || true
exec tail -f /dev/null
