#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
LOG_FILE="/var/log/daily-update.log"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" | tee -a "$LOG_FILE"
}

if [[ "$EUID" -ne 0 ]]; then
  echo "Uruchom ten skrypt jako root (np. przez sudo)." >&2
  exit 1
fi

log "Start codziennych aktualizacji (APT + Tailscale)."

log "Aktualizacja listy pakietów i systemowych paczek (apt)..."
apt-get update -y
apt-get upgrade -y
apt-get autoremove -y

if command -v tailscale >/dev/null 2>&1; then
  log "Aktualizacja Tailscale..."
  tailscale update --yes
else
  log "Pominięto Tailscale: polecenie 'tailscale' nie jest zainstalowane."
fi

log "Zakończono pomyślnie."