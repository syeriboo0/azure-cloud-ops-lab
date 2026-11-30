#!/usr/bin/env bash
# sysreport.sh - weekly server health report, uploaded to Azure Blob Storage
set -uo pipefail
source "$HOME/.sysreport.conf"          # provides SA (storage account name)
CONTAINER="reports"
HOST=$(hostname)
STAMP=$(date +%Y-%m-%d_%H%M)
OUT="/var/tmp/sysreport_${HOST}_${STAMP}.txt"

{
  echo "=== System report: $HOST ==="
  echo "Generated: $(date)"
  echo
  echo "--- Uptime and load ---";   uptime
  echo
  echo "--- CPU ---";               echo "vCPUs: $(nproc)"; top -bn1 | head -5
  echo
  echo "--- Memory ---";            free -h
  echo
  echo "--- Disk ---";              df -h /
  DISK_PCT=$(df --output=pcent / | tail -1 | tr -dc '0-9')
  if [ "$DISK_PCT" -ge 80 ]; then echo "WARNING: root disk ${DISK_PCT}% full"
  else echo "OK: root disk ${DISK_PCT}% used"; fi
  echo
  echo "--- Top 5 processes by memory ---"
  ps -eo pid,comm,%mem,%cpu --sort=-%mem | head -6
  echo
  echo "--- Services ---"
  for s in nginx ssh; do echo "$s: $(systemctl is-active "$s")"; done
  echo
  echo "--- Failed units ---"
  systemctl --failed --no-legend || true
  echo
  echo "--- Pending package updates ---"
  apt list --upgradable 2>/dev/null | tail -n +2 | wc -l
  echo
  echo "--- Failed SSH logins (last 7 days) ---"
  journalctl -u ssh --since "7 days ago" --no-pager 2>/dev/null | grep -cE "Failed|Invalid user" || true
} > "$OUT"

# Get a token for Azure Storage from the VM's managed identity (no keys stored)
TOKEN=$(curl -s -H Metadata:true \
  "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fstorage.azure.com%2F" \
  | python3 -c 'import sys,json; print(json.load(sys.stdin)["access_token"])')

# Upload the report as a blob
CODE=$(curl -s -o /dev/null -w "%{http_code}" -X PUT -T "$OUT" \
  -H "Authorization: Bearer $TOKEN" \
  -H "x-ms-version: 2021-08-06" \
  -H "x-ms-blob-type: BlockBlob" \
  -H "Content-Type: text/plain" \
  "https://${SA}.blob.core.windows.net/${CONTAINER}/$(basename "$OUT")")

if [ "$CODE" = "201" ]; then echo "$(date) uploaded $(basename "$OUT")"
else echo "$(date) upload FAILED (HTTP $CODE)"; exit 1; fi

# Keep only the last 8 weeks of local copies
find /var/tmp -name 'sysreport_*.txt' -mtime +56 -delete
