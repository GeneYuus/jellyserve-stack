#!/bin/sh
# Media Medic ΓÇö Portable RDT-Client / qBittorrent Completion Hook (Pass 11)
# Zero Sonarr/Radarr API keys required. Pings Media Medic on download completion.
# Optional auth: set MM_WEBHOOK_SECRET in RDT-Client's container environment.
# Usage in RDT-Client external command: /path/to/mm_rdtclient_complete.sh "%N" "%L" "%I"
set -eu

DEFAULT_MM_ENDPOINT=http://media-medic:3090/api/pipeline/download-complete
MM_ENDPOINT="${MM_DOWNLOAD_COMPLETE_URL:-$DEFAULT_MM_ENDPOINT}"
TITLE="${1:-}"
CATEGORY="${2:-}"
EXTERNAL_ID="${3:-$TITLE}"

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\r\n' '  '
}

ESC_TITLE="$(json_escape "$TITLE")"
ESC_CATEGORY="$(json_escape "$CATEGORY")"
ESC_ID="$(json_escape "$EXTERNAL_ID")"

PAYLOAD=$(printf '{"client":"rdtclient","external_id":"%s","title":"%s","category":"%s","status":"completed"}' "$ESC_ID" "$ESC_TITLE" "$ESC_CATEGORY")

if [ -n "${MM_WEBHOOK_SECRET:-}" ]; then
  curl -fsS -m 10 -X POST "$MM_ENDPOINT" \
    -H "Content-Type: application/json" \
    -H "X-MM-Webhook-Secret: ${MM_WEBHOOK_SECRET}" \
    -d "$PAYLOAD" >/dev/null || true
else
  curl -fsS -m 10 -X POST "$MM_ENDPOINT" \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD" >/dev/null || true
fi
