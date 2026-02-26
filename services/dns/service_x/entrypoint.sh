#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.2.0.3 || true
exec named -f -g -u bind