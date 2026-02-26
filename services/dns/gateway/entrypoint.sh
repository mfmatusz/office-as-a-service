#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.1.0.2 || true
exec named -f -g -u bind