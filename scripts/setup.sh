#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [ ! -f .env ]; then
  cp .env.example .env
  echo "[setup] Created .env from .env.example"
fi

# Generate a random ARR_WEBHOOK_SECRET if currently empty
if grep -Eq '^ARR_WEBHOOK_SECRET=$' .env; then
  if command -v openssl >/dev/null 2>&1; then
    SECRET="$(openssl rand -hex 24)"
  else
    SECRET="$(python3 -c 'import secrets; print(secrets.token_hex(24))')"
  fi
  sed -i.bak "s/^ARR_WEBHOOK_SECRET=$/ARR_WEBHOOK_SECRET=${SECRET}/" .env && rm -f .env.bak
  echo "[setup] Generated random ARR_WEBHOOK_SECRET in .env"
fi

# Load paths from .env
set -a
# shellcheck disable=SC1091
source .env
set +a

CONFIG_ROOT="${CONFIG_ROOT:-./config}"
MEDIA_ROOT="${MEDIA_ROOT:-./media}"
STAGING_ROOT="${STAGING_ROOT:-./staging}"

echo "[setup] Creating directory structure..."
mkdir -p   "${CONFIG_ROOT}/jellyfin"   "${CONFIG_ROOT}/seerr"   "${CONFIG_ROOT}/sonarr"   "${CONFIG_ROOT}/radarr"   "${CONFIG_ROOT}/prowlarr"   "${CONFIG_ROOT}/sabnzbd"   "${CONFIG_ROOT}/tracearr"   "${CONFIG_ROOT}/tugtainer"   "${MEDIA_ROOT}/Downloads/usenet/incomplete"   "${MEDIA_ROOT}/Downloads/usenet/complete/movies"   "${MEDIA_ROOT}/Downloads/usenet/complete/tv"   "${MEDIA_ROOT}/Downloads/torrents"   "${MEDIA_ROOT}/Movies"   "${MEDIA_ROOT}/TV"   "${MEDIA_ROOT}/Music"   "${STAGING_ROOT}"

chmod +x scripts/hooks/sabnzbd-refresh-arr.py scripts/hooks/rdtclient-refresh-arr.sh scripts/verify.sh

echo "[setup] Validating docker-compose.yml..."
docker compose config --quiet
echo "[setup] Ready! Review .env, then run: docker compose up -d"
