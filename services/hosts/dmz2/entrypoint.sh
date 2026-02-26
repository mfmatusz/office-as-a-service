#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.2.2.2 || true
exec tail -f /dev/null
