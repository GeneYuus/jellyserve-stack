# Jellyserve - Gatekeeper-Hardened Self-Hosted Media Pipeline

A turnkey, cross-platform Docker Compose media stack built around **[Media Medic](https://github.com/GeneYuus/media-medic)** as an automated **Quality Gatekeeper**, SSD-staged lossless remux orchestrator, music library auditor, and unified control plane for **[Jellyfin](https://github.com/jellyfin/jellyfin), [Seerr](https://github.com/seerr-team/seerr), [Sonarr](https://github.com/Sonarr/Sonarr), [Radarr](https://github.com/Radarr/Radarr), [Bazarr](https://github.com/morpheus65535/bazarr), [Prowlarr](https://github.com/Prowlarr/Prowlarr), FlareSolverr, [SABnzbd](https://github.com/sabnzbd/sabnzbd), and [RDT-Client](https://github.com/rogerfar/rdt-client)**.

Designed for **one-command replication** across Linux, macOS, Windows (Docker Desktop / WSL2), Unraid, and NAS hosts with zero hardcoded paths, zero `host.docker.internal` hacks, and automated post-boot service wiring.

---

## Canonical 10-Step Order of Detection

| Step | Service | Detection & Action | Key Invariant |
| :--- | :--- | :--- | :--- |
| **1** | **[Seerr](https://github.com/seerr-team/seerr)** (`:5055`) | Approved request fires `POST /api/webhooks/seerr` (`1/6 requested`) | Profile-gated auto-search only for `MEDIA_MEDIC_SEERR_AUTO_{MOVIE,TV}_PROFILES`; manual profiles wait for interactive selection |
| **2** | **[Prowlarr](https://github.com/Prowlarr/Prowlarr)** (`:9696`) + **FlareSolverr** (`:8191`) | Indexer queries; [Media Medic](https://github.com/GeneYuus/media-medic) Watchdog sweeps every 6h (`15s` timeout) | Auto-suspends hanging torrent trackers while protecting Usenet (`NZBgeek`) |
| **3** | **[Radarr](https://github.com/Radarr/Radarr)** (`:7878`) / **[Sonarr](https://github.com/Sonarr/Sonarr)** (`:8989`) - Grab | Dispatches release to downloader (`1/6 grabbed`) | Correlates `downloadId` + `tmdbId`/`tvdbId` onto the existing [Seerr](https://github.com/seerr-team/seerr) trace |
| **4** | **[SABnzbd](https://github.com/sabnzbd/sabnzbd)** (`:8080`) / **[RDT-Client](https://github.com/rogerfar/rdt-client)** (`:6500`) | Downloads on SSD `/staging/{sabnzbd,rdtclient}` (`2/6 downloading -> downloaded`) | Download Bridge polls live `%`; read-only `/hooks:ro` triggers `POST /api/hooks/download-complete` -> `RefreshMonitoredDownloads` |
| **5** | **[Radarr](https://github.com/Radarr/Radarr) / [Sonarr](https://github.com/Sonarr/Sonarr)** - Import | Moves `/staging/*` -> `/data/{Movies,TV}` and fires webhook (`3/6 imported`) | `Media Medic` webhook: `onDownload=True, onUpgrade=True, onRename=False`; native [Jellyfin](https://github.com/jellyfin/jellyfin) Connect: `onDownload=False, onUpgrade=False, onRename=True` |
| **6** | **[Media Medic](https://github.com/GeneYuus/media-medic)** (`:3090`) - Probe & Remux | Translates `ARR_PATH_MAPS`, probes via `ffprobe`, checks `mtime_ns` loop guard (`4/6 remuxing`) | Enforces `C_MIN_FREE_GB` / `D_MIN_FREE_GB` disk circuit breaker; `DIRECT_PLAY_READY` skips Step 7 |
| **7** | **[Media Medic](https://github.com/GeneYuus/media-medic)** - Atomic Swap | Pre-swap integrity + duration gate -> off-drive backup -> `.mm.part` SHA-256 replace (`5/6 swapping`) | Streams live Backup/Write `%` + MB/s; wipes `/remux-work/<job_id>` to 0 bytes; active swaps immune to stale-trace watchdog |
| **8** | **[Jellyfin](https://github.com/jellyfin/jellyfin)** (`:8096`) | [Media Medic](https://github.com/GeneYuus/media-medic) triggers explicit library refresh (`6/6 ready`) | Uses `Authorization: MediaBrowser Token="..."` + safe missing-file pruning (`HTTP 204`) |
| **9** | **[Bazarr](https://github.com/morpheus65535/bazarr)** (`:6767`) | Syncs via [Sonarr](https://github.com/Sonarr/Sonarr)/[Radarr](https://github.com/Radarr/Radarr) SignalR; queried on terminal remux completion | Uses env `BAZARR_URL` + `BAZARR_API_KEY`; standalone [Bazarr](https://github.com/morpheus65535/bazarr) Telegram notifier stays disabled |
| **10** | **Telegram / ntfy / Discord** & **Tracearr** | Single live-editing card per `trace_id` (`1/6`-`6/6`, auto-close `#active`) | Passive analytics via Tracearr; Music Curator & `/control4` backups remain isolated |

---

## Media Medic Capabilities (Passes 12-18)

- **Are.na / `loc.al`-Parity UI:** CSS-first Tailwind v4 (`@aredotna/tokens`) across 4 palettes (`light`, `dark`, `dawn`, `dusk` + `system`/`twilight`), `--font-areal`, `tabular-nums`, 1px monochrome hairlines, and 360px single-column responsiveness for **nzb360** Custom Web Tabs.
- **24-Check Pipeline Doctor (`GET /api/doctor`):** Audits [Sonarr](https://github.com/Sonarr/Sonarr), [Radarr](https://github.com/Radarr/Radarr), [Jellyfin](https://github.com/jellyfin/jellyfin), [Bazarr](https://github.com/morpheus65535/bazarr), [Prowlarr](https://github.com/Prowlarr/Prowlarr), mount writability, `/staging` topology drift, downloader heartbeats, and Arr webhook parity - with one-click repair (`POST /api/doctor/sync-arr-webhooks`).
- **SSD Staging & Disk-Guard (`/api/staging/status`):** Keeps downloads and FFmpeg remuxes off spinning media drives (`/staging`, `/remux-work`, `/remux-out`), pauses before exhausting disk space, and sweeps abandoned temp dirs without touching downloader queues.
- **Synthetic Dry-Run Simulator (`POST /api/pipeline/simulate`):** Walks full Movie/TV traces through every stage, SSE stream, and Telegram card preview with zero writes to `/media/*`.
- **Windows Host SSH Recovery Bridge (`/api/system/ssh/*`):** Optional TCP probe, bridge trigger, and PowerShell 5.1 watchdog script generator for Docker Desktop hosts.

---

## Services & Compose Profiles

| Profile | Services |
| :--- | :--- |
| *(default)* | `jellyfin`, `seerr`, `sonarr`, `radarr`, `prowlarr`, `flaresolverr`, `bazarr`, `sabnzbd`, `rdtclient`, `[media-medic](https://github.com/GeneYuus/media-medic)` |
| `extras` | Optional companion apps (`tracearr`, `miniflux`, `mealie`, `dockge`, etc. when enabled) |

All services use `restart: unless-stopped` and internal Docker DNS (never `host.docker.internal`).

---

## Quick Start

```bash
git clone [https://github.com/GeneYuus/[jellyserve-stack](https://github.com/GeneYuus/jellyserve-stack).git](https://github.com/GeneYuus/[jellyserve-stack](https://github.com/GeneYuus/jellyserve-stack).git)
cd [jellyserve-stack](https://github.com/GeneYuus/jellyserve-stack)
./scripts/setup.sh      # Linux / macOS
# or on Windows PowerShell:
.\scripts\setup.ps1
```

Review `.env` (set `MEDIA_ROOT`, `CONFIG_ROOT`, `STAGING_ROOT`, `D_MIN_FREE_GB`, and API keys), then launch:

```bash
# Pull prebuilt GHCR Media Medic image + stack
docker compose up -d

# Optional GPU overrides (Linux)
docker compose -f docker-compose.yml -f compose.gpu-intel.yml up -d
docker compose -f docker-compose.yml -f compose.gpu-nvidia.yml up -d
```

---

## Post-Boot Wiring & Verification

1. **[Jellyfin](https://github.com/jellyfin/jellyfin) (`:8096`):** Create Movies (`/data/Movies`), Shows (`/data/TV`), and Music (`/data/Music`), then generate an API key.
2. **[Prowlarr](https://github.com/Prowlarr/Prowlarr) (`:9696`) + Downloaders (`:8080`, `:6500`):** Point completed paths at `/staging/sabnzbd` and `/staging/rdtclient` and attach the read-only `/hooks` scripts.
3. **[Media Medic](https://github.com/GeneYuus/media-medic) (`:3090` -> Pipeline -> Setup & Doctor):** Add keys, run **Audit Stack** / **Pipeline Doctor**, and click **Auto-Wire Stack** to enforce Gatekeeper rules.
4. **[Seerr](https://github.com/seerr-team/seerr) (`:5055`) & [Bazarr](https://github.com/morpheus65535/bazarr) (`:6767`):** Connect internal service names (`jellyfin:8096`, `radarr:7878`, `sonarr:8989`); keep [Bazarr](https://github.com/morpheus65535/bazarr)'s standalone Telegram notifier disabled.
5. **End-to-End Smoke Test:**

```bash
./scripts/verify.sh     # Linux / macOS
.\scripts\verify.ps1   # Windows PowerShell
```

---

## Updating & Maintenance

```bash
docker compose pull --ignore-buildable --ignore-pull-failures
docker compose up -d
docker image prune -f
```

### Operational Notes
- **[Jellyfin](https://github.com/jellyfin/jellyfin) v12.4+ Auth:** Always use `Authorization: MediaBrowser Token="<API_KEY>"` rather than standalone `X-Emby-Token`.
- **[RDT-Client](https://github.com/rogerfar/rdt-client) DB:** Persisted inside `${MEDIA_ROOT}/db/rdtclient.db`; include it in config backups.
- **Read-Only `/hooks:ro`:** Downloader scripts must never write temporary files or `__pycache__` into `/hooks`.
