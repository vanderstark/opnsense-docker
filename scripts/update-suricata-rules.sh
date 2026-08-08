#!/bin/bash
# Update Suricata rules - jalan via cron harian
set -euo pipefail

echo "[*] Updating Suricata rules..."
docker compose exec -T suricata suricata-update enable-source et/open
docker compose exec -T suricata suricata-update enable-source et/pro
docker compose exec -T suricata suricata-update

echo "[*] Restarting Suricata to load new rules..."
docker compose restart suricata

echo "[✓] Rules updated at $(date)"