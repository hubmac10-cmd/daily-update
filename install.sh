#!/usr/bin/env bash
set -euo pipefail

GITHUB_USER="hubmac10-cmd"
GITHUB_REPO="daily-update"
GITHUB_BRANCH="main"

RAW_BASE_URL="https://raw.githubusercontent.com/${GITHUB_USER}/${GITHUB_REPO}/${GITHUB_BRANCH}"
TARGET_SCRIPT="/usr/local/bin/daily-update.sh"
CRON_SCHEDULE="0 15 * * *"
CRON_JOB="$CRON_SCHEDULE $TARGET_SCRIPT"
TMP_DIR=""

log() {
  echo "[install] $*"
}

err() {
  echo "[install][ERROR] $*" >&2
}

cleanup() {
  local exit_code=$?
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf -- "$TMP_DIR"
  fi
  exit "$exit_code"
}

trap cleanup EXIT INT TERM

if [[ "$EUID" -ne 0 ]]; then
  err "Uruchom instalator jako root (np. curl -sSL ... | sudo bash)."
  exit 1
fi

for cmd in curl install crontab grep; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    err "Brak wymaganego polecenia: $cmd"
    exit 1
  fi
done

TMP_DIR="$(mktemp -d)"
DOWNLOADED_SCRIPT="$TMP_DIR/daily-update.sh"

log "Pobieram daily-update.sh z ${RAW_BASE_URL}/daily-update.sh..."
curl -fsSL "${RAW_BASE_URL}/daily-update.sh" -o "$DOWNLOADED_SCRIPT"

log "Instaluję skrypt w $TARGET_SCRIPT..."
install -m 0755 "$DOWNLOADED_SCRIPT" "$TARGET_SCRIPT"

log "Konfiguruję zadanie cron dla roota ($CRON_SCHEDULE)..."
EXISTING_CRONTAB="$(crontab -l 2>/dev/null || true)"

if grep -Fqx "$CRON_JOB" <<< "$EXISTING_CRONTAB"; then
  log "Zadanie cron już istnieje — pomijam dodawanie duplikatu."
else
  {
    if [[ -n "$EXISTING_CRONTAB" ]]; then
      printf '%s\n' "$EXISTING_CRONTAB"
    fi
    printf '%s\n' "$CRON_JOB"
  } | crontab -
  log "Dodano wpis do crontab roota."
fi

log "Gotowe! Skrypt będzie uruchamiany codziennie o 15:00."
log "Logi: /var/log/daily-update.log"