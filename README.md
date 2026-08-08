# OPNsense Docker — Monitoring & Detection Stack

**Stack Docker Compose untuk monitoring jaringan yang terhubung ke firewall OPNsense** — berisi **Suricata, Zeek, CrowdSec, Grafana**.

> ⚠️ **PERINGATAN PENTING:**  
> Stack ini **BUKAN pengganti firewall OPNsense**. OPNsense adalah OS FreeBSD lengkap yang **harus diinstal bare-metal/VM** (lihat repo terpisah: **`opnsense-monolith`**).  
> Image Docker `demisto/opnsense` di Docker Hub **hanya wrapper CLI (~33MB)**, bukan firewall OPNsense asli.  
> Stack ini berfungsi **sebagai pelengkap monitoring** yang menerima traffic mirror dari OPNsense.

## Arsitektur

```
[INTERNET]
    │
    ▼
[OPNsense Firewall] ──────► Bare-metal/VM (repo: opnsense-monolith)
    │    │
    │    ├── SPAN/Mirror Port (traffic copy) ──────► [Suricata IDS/IPS] (container)
    │    │                                         ├── Logs → Wazuh / Grafana
    │    │                                         └── Blocks → CrowdSec bouncer
    │    │
    │    ├── SPAN/Mirror Port ────────────────────► [Zeek NSM] (container)
    │    │                                         ├── Logs → Elastic/OpenSearch
    │    │                                         └── Anomali → AI Monitoring (LLM)
    │    │
    │    └── Syslog / API ────────────────────────► [CrowdSec Agent] (container)
    │                                              ├── Analisis log
    │                                              └── Auto-block IP → OPNsense API
    │
    ▼
[Grafana Dashboard] ◄──── Metrics dari semua komponen di atas
```

## Stack yang Termasuk

| Service | Image | Peran |
|---------|-------|-------|
| `suricata` | `jasonish/suricata:latest` | IDS/IPS analisis traffic mirror |
| `zeek` | `zeek/zeek:latest` | Network Security Monitoring (behavioral) |
| `crowdsec` | `crowdsec/crowdsec:latest` | Log analysis + auto-block IP |
| `crowdsec-bouncer-firewall` | `crowdsec/cs-firewall-bouncer:latest` | Enforce block ke OPNsense via API |
| `grafana` | `grafana/grafana:latest` | Dashboard visualisasi |

## Quick Start

```bash
# 1. Pastikan OPNsense sudah terinstall & jalan (repo: opnsense-monolith)
# 2. Setup SPAN/Mirror port di OPNsense menuju interface yang di-share ke container

# 3. Copy & edit konfigurasi
cp .env.example .env
# Edit .env:
#   - OPNSENSE_API_KEY=...     (buat di OPNsense: System > Access > Users > API)
#   - OPNSENSE_API_SECRET=...
#   - OPNSENSE_URL=https://<OPNSENSE_IP>:443
#   - CROWDSEC_ENROLL_KEY=...  (opsional, untuk console terpusat)

# 4. Jalankan
docker compose up -d

# 5. Akses Grafana
#    URL: http://localhost:3000
#    Login: admin / (lihat .env -> GRAFANA_PASSWORD)
```

## Prasyarat

| Kebutuhan | Detail |
|-----------|--------|
| **SPAN/Mirror Port** | OPNsense harus bisa mirror traffic ke interface fisik/virtual yang di-share ke container (`macvlan` atau `host network`) |
| **OPNsense API** | Aktifkan di `System > Settings > Administration > REST API Access` → buat user dengan privilege `User - System - Config` |
| **Docker Host** | Linux host dengan akses ke jaringan mirror (bisa di server terpisah) |
| **Kernel modules** | `iptables` / `nftables` untuk bouncer |

## Konfigurasi .env (Penting)

| Variabel | Deskripsi | Contoh |
|----------|-----------|--------|
| `OPNSENSE_URL` | URL OPNsense Web GUI | `https://192.168.1.1:443` |
| `OPNSENSE_API_KEY` | API Key dari OPNsense | `p6...` |
| `OPNSENSE_API_SECRET` | API Secret dari OPNsense | `Ab...` |
| `CROWDSEC_ENROLL_KEY` | Key untuk enroll ke CrowdSec Console (opsional) | `abc123...` |
| `GRAFANA_PASSWORD` | Password admin Grafana | `StrongPass123!` |
| `SURICATA_INTERFACE` | Interface container yang mendapat traffic mirror | `eth1` |
| `ZEEK_INTERFACE` | Interface Zeek untuk capture | `eth1` |

## Integrasi dengan OPNsense

### 1. Setup SPAN/Mirror Port di OPNsense

```
Interfaces > Other Types > SPAN
  - Source: WAN (atau interface yang mau dimonitor)
  - Destination: Interface fisik terhubung ke Docker host
```

Atau pakai **pfsync/SPAN via VMware** kalau OPNsense jalan di VM.

### 2. CrowdSec Bouncer → Block ke OPNsense

`crowdsec-bouncer-firewall` akan memanggil OPNsense API untuk tambah rule block IP:
```bash
# Di container bouncer, otomatis jalan:
# POST /api/firewall/alias/addItem/blocked_ips
# { "address": "<malicious_ip>", "description": "CrowdSec block" }
```

### 3. Suricata Rules Update

```bash
# Auto-update rules (cron di host):
docker compose exec suricata suricata-update enable-source et/open
docker compose exec suricata suricata-update
docker compose restart suricata
```

## Grafana Dashboard

Import dashboard berikut di Grafana:
- **Suricata** (ID: 16216 atau search "Suricata")
- **Zeek** (custom, pakai datasource Loki/Elastic)
- **CrowdSec** (ID: 13111 atau search "CrowdSec")

Dashboard OPNsense sudah tersedia di repo monolith.

## Struktur Repo

```
opnsense-docker/
├── docker-compose.yml
├── .env.example
├── .gitignore
├── README.md
├── config/
│   ├── suricata/
│   │   ├── suricata.yaml
│   │   └── rules/
│   ├── zeek/
│   │   └── local.zeek
│   ├── crowdsec/
│   │   └── acquis.yaml
│   └── grafana/
│       └── dashboards/
└── scripts/
    └── update-suricata-rules.sh
```

## License

MIT. Komponen masing-masing punya lisensi sendiri (Suricata GPLv2, Zeek BSD, CrowdSec MIT, Grafana AGPLv3).