#!/bin/bash
set -e

ip route del default || true
ip route add default via 10.2.1.2 || true
exec rsyslogd -n