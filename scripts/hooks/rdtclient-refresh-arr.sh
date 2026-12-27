#!/bin/sh
# Portable RDT-Client completion hook.
# Configure in RDT-Client:
#   RunOnTorrentCompleteFileName = /bin/sh
#   RunOnTorrentCompleteArguments = /hooks/rdtclient-refresh-arr.sh
# Reads SONARR_URL, SONARR_API_KEY, RADARR_URL, RADARR_API_KEY from container env.
set -eu

sleep 2

post_refresh() {
  _url="$1"
  _key="$2"
  [ -n "$_url" ] && [ -n "$_key" ] || return 0
  if command -v curl >/dev/null 2>&1; then
    curl -fsS -o /dev/null -X POST       -H "X-Api-Key: ${_key}"       -H "Content-Type: application/json"       -d '{"name":"RefreshMonitoredDownloads"}'       "${_url%/}/api/v3/command" || true
  elif command -v wget >/dev/null 2>&1; then
    wget -qO- --header="X-Api-Key: ${_key}"       --header="Content-Type: application/json"       --post-data='{"name":"RefreshMonitoredDownloads"}'       "${_url%/}/api/v3/command" >/dev/null 2>&1 || true
  fi
}

post_refresh "${SONARR_URL:-http://sonarr:8989}" "${SONARR_API_KEY:-}"
post_refresh "${RADARR_URL:-http://radarr:7878}" "${RADARR_API_KEY:-}"
