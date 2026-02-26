#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.3.0.3 || true
exec tail -f /dev/null
