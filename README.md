# Office-as-a-Service

A fully containerised enterprise-network simulation built with **Docker Compose**. The environment models a realistic multi-zone office network complete with firewalls, routing, IPSec site-to-site VPN, DNS, NIDS (Suricata), a SIEM, EDR, centralised log collection, and a vulnerability scanner (Nessus).

> **Purpose:** Demonstrates hands-on network security engineering — firewall policy design, network segmentation, IPSec VPN, intrusion detection, and security monitoring — entirely inside Docker.

---

## Architecture

```
Internet (simulated)
       │
  ┌────┴────────────────────────────────────────────────────────────────────┐
  │  gateway_firewall  (10.1.0.2)  — IPSec VPN + NAT + perimeter rules      │
  │  gateway_nids      (10.1.0.20) — Suricata IDS on gateway DMZ            │
  │  gateway_dns       (10.1.0.30) — BIND9 recursive resolver               │
  └───────────────────────────── Gateway DMZ (10.1.0.0/24) ─────────────────┘
                    │
  ┌─────────────────┴──────────────────────────────────────────────────────┐
  │  main_firewall (10.2.0.3)   — inter-zone routing and policy enforcement │
  └─────────┬──────────────┬────────────────┬────────────────┬─────────────┘
            │              │                │                │
  ┌─────────▼──────┐ ┌─────▼────────┐ ┌────▼──────────┐ ┌──▼───────────────┐
  │  Service-X     │ │  Green Zone  │ │   Red Zone    │ │  Security Infra  │
  │  (10.2.0.0/24) │ │ (10.3.0.0/24)│ │ (10.4.0.0/24) │ │  (10.2.1.0/24)  │
  │                │ │              │ │               │ │                  │
  │  service_x_dns │ │ green_host1  │ │ red_firewall  │ │  security_fw     │
  │  service_x_nids│ │ green_host2  │ │ red_host1     │ │  siem            │
  │  host1 / host2 │ │              │ │ red_host2     │ │  edr             │
  │                │ └──────────────┘ └───────────────┘ │  log_collector   │
  │  dmz2_firewall ─────────────────────────────────────┤  vuln_scanner    │
  └────────────────┘                                    └──────────────────┘
            │
  ┌─────────▼──────────────────────────────────────────────────────────────┐
  │  DMZ #2 (10.2.2.0/24)                                                   │
  │  vpn_controller (10.2.2.50) — OpenVPN server                           │
  │  dmz2_host1 / dmz2_host2                                               │
  └─────────────────────────────────────────────────────────────────────────┘

  Remote Office (192.168.0.0/24)  ←──── IPSec IKEv2 VPN ────→  gateway_firewall
  ro_firewall (192.168.0.2)
  ro_host1    (192.168.0.100)
```

### Network zones

| Zone | Subnet | Purpose |
|------|--------|---------|
| Gateway DMZ | `10.1.0.0/24` | Internet-facing perimeter — NAT, VPN endpoint, DNS |
| Service-X | `10.2.0.0/24` | Internal application servers |
| Security Infra | `10.2.1.0/24` | SIEM, EDR, log collector, vulnerability scanner |
| DMZ #2 | `10.2.2.0/24` | VPN gateway, secondary web-facing services |
| Green | `10.3.0.0/24` | Trusted internal workstations |
| Red | `10.4.0.0/24` | Isolated / untrusted segment |
| Remote Office | `192.168.0.0/24` | Branch office connected via IPSec site-to-site VPN |

---

## Services

### Firewalls
| Container | Role |
|-----------|------|
| `main_firewall` | Core inter-zone router and policy enforcer |
| `gateway_firewall` | Perimeter firewall with NAT, IPSec IKEv2 VPN endpoint |
| `dmz2_firewall` | DMZ #2 boundary |
| `security_firewall` | Security infrastructure boundary |
| `red_firewall` | Red zone isolation |
| `ro_firewall` | Remote office firewall and IPSec IKEv2 VPN endpoint |

All firewalls run **iptables** in Docker containers with `NET_ADMIN` + `NET_RAW` capabilities.

### Networking
| Container | Role |
|-----------|------|
| `gateway_nids` | [Suricata](https://suricata.io/) IDS monitoring the gateway DMZ |
| `service_x_nids` | Suricata IDS monitoring the service-X zone |
| `gateway_dns` | [BIND9](https://www.isc.org/bind/) recursive resolver for gateway DMZ |
| `service_x_dns` | BIND9 recursive resolver for service-X zone |
| `vpn_controller` | OpenVPN server stub (requires PKI setup) |

### Security Infrastructure
| Container | IP | Role |
|-----------|----|------|
| `siem` | `10.2.1.30` | Central syslog receiver (rsyslog UDP/514) |
| `edr` | `10.2.1.10` | Endpoint detection & response stub (rsyslog + auditd) |
| `log_collector` | `10.2.1.20` | Log aggregator forwarding to SIEM |
| `vulnerability_scanner` | `10.2.1.50` | [Tenable Nessus](https://www.tenable.com/products/nessus) — web UI on port 8834 |

### Website
| Container | Role |
|-----------|------|
| `website` | nginx-based About page — web UI on port 8080 |

The website is hosted in DMZ #2 (`10.2.2.10`) and serves an About page describing the project's architecture, features, and technology stack. It is available at **http://localhost:8080** once the stack is running.

### Hosts
Simulated workstations/servers used to test connectivity and firewall rules:
`service_x_host1/2`, `green_host1/2`, `red_host1/2`, `dmz2_host1/2`, `ro_host1`.

---

## Prerequisites

- **Docker** ≥ 20.10
- **Docker Compose** v2 (`docker compose`) or v1 (`docker-compose`)
- Linux host (or Docker Desktop on macOS/Windows with kernel ≥ 5.x for iptables support)

---

## Quick Start

```bash
# 1. Clone the repository
git clone <repo-url>
cd office-as-a-service

# 2. Configure environment variables
cp .env.example .env
# Edit .env and set a strong IPSEC_PSK and Nessus credentials

# 3. Build and start all services
docker compose up -d --build

# 4. Check status
docker compose ps
```

The Nessus web UI will be available at **https://localhost:8834** once the
`vulnerability_scanner` container has finished initialising (≈ 1–2 minutes).

The project website (About page) is available immediately at **http://localhost:8080**.

---

## IPSec VPN

The `gateway_firewall` ↔ `ro_firewall` tunnel is an **IKEv2 site-to-site VPN** using strongSwan.
The pre-shared key is read at container start-up from the `IPSEC_PSK` environment variable
(set in `.env`) — it is **never** baked into any image.

Both sides use `aes256-sha384-modp2048` for IKE and ESP.

---

## Firewall Policy Overview

| Source zone | Destination zone | Permitted traffic |
|-------------|------------------|--------------------|
| Gateway DMZ | Service-X | HTTP/HTTPS (80, 443) |
| Gateway DMZ | Security Infra | Syslog (UDP 514) |
| Gateway DMZ | Red / Green | **blocked** |
| Service-X | Green | HTTP/HTTPS, web services |
| Service-X | Security Infra | Syslog (UDP 514) |
| Service-X | Red | **blocked** |
| Security Infra | Any | Administrative SSH (22), HIDS (1514), Nessus scans |
| Internet | Gateway | HTTPS (443), IPSec (500/4500), OpenVPN (1194) |

---

## Running the E2E Tests

The test script validates routing, connectivity and firewall policies from
inside the running containers using `docker exec`:

```bash
bash tests/e2e.sh
```

Expected output:

```
[PASS] main_firewall is running
[PASS] gateway_firewall is running
...
[PASS] green_host1 → gateway (ICMP)
[PASS] red zone blocked from service-x zone
...
Tests passed: 20 / 20
```

---

## Security Notes

- The `IPSEC_PSK` and Nessus credentials are stored in `.env` (git-ignored).
  **Never commit `.env` to version control.**
- All container images are based on `ubuntu:20.04` and `tenable/nessus:latest-ubuntu`;
  update the base image pins periodically.
- Firewall containers require `privileged: true` or `NET_ADMIN`+`NET_RAW` capabilities.
  Review the minimal-privilege requirements for your threat model before deploying.

---

## Project Structure

```
office-as-a-service/
├── docker-compose.yml          # Full stack definition
├── .env.example                # Environment variable template
├── tests/
│   └── e2e.sh                  # End-to-end functional test suite
└── services/
    ├── firewalls/
    │   ├── main/               # Core inter-zone firewall
    │   ├── gateway/            # Perimeter firewall + IPSec VPN
    │   ├── dmz2/               # DMZ #2 firewall
    │   ├── security/           # Security zone firewall
    │   ├── red/                # Red zone firewall
    │   └── ro/                 # Remote office firewall + IPSec VPN
    ├── dns/
    │   ├── gateway/            # BIND9 resolver — gateway DMZ
    │   └── service_x/          # BIND9 resolver — service-X zone
    ├── nids/
    │   ├── gateway/            # Suricata IDS — gateway DMZ
    │   └── service_x/          # Suricata IDS — service-X zone
    ├── security/
    │   ├── siem/               # Centralised syslog receiver
    │   ├── edr/                # EDR stub with auditd
    │   ├── log_collector/      # Log aggregator
    │   └── vulnerability_scanner/  # Tenable Nessus
    ├── hosts/                  # Simulated workstations per zone
    ├── vpn_controller/         # OpenVPN server stub
    └── website/                # nginx About page (port 8080)
```
