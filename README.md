# Jellyserve — Gatekeeper-Hardened Self-Hosted Media Pipeline

A turnkey, cross-platform Docker Compose media stack built around **Media Medic** as an automated **Quality Gatekeeper**, lossless-video remux orchestrator, music library auditor, and unified control plane for **Jellyfin, Seerr, Sonarr, Radarr, Prowlarr, FlareSolverr, SABnzbd, and RDT-Client**.

Designed for **one-command replication** across Linux, macOS, Windows (Docker Desktop / WSL2), Unraid, and NAS hosts with zero hardcoded paths, zero `host.docker.internal` loopback hacks, and automated post-boot service wiring.

---

## Architecture & Automated Flow

```text
  [Seerr :5055] ──(Requests)──► [Sonarr :8989 / Radarr :7878] ◄── [Prowlarr :9696 + FlareSolverr]
                                         │        ▲                          ▲
                             (Manual or  │        │ (Instant Import          │ (Native 6h
                              Auto Grab) ▼        │  Refresh Hook)           │  Watchdog)
                               [SABnzbd :8080 / RDT-Client :6500]            │
                                         │                                   │
                           /data/Downloads (Isolated from Jellyfin)          │
                                         │ (Atomic Hardlink / Move)          │
                                         ▼                                   │
                            /data/Movies & /data/TV                          │
                                         │                                   │
                         On Import / Upgrade Webhook                         │
                                         ▼                                   │
                         ┌───────────────────────────────┐───────────────────┘
                         │     Media Medic (:3090)       │
                         │ • Origin Language Guard ≥0.95 │
                         │ • Fast SSD Staging (/staging) │
                         │ • Roku/TV Safe Track 0 Remux  │
                         │ • Post-Swap Loop Suppression  │
                         │ • Live SSE + Telegram/ntfy    │
                         └──────────────┬────────────────┘
                                        │ Explicit API Refresh (MediaBrowser Token)
                                        ▼
                                 [Jellyfin :8096]
                      (Reads ONLY /data/Movies, /data/TV, /data/Music)
```

### Core Guarantees
- **Strict Gatekeeper Isolation:** Jellyfin only mounts `/data/Movies`, `/data/TV`, and `/data/Music` (read-only) — never `/data/Downloads`. Sonarr and Radarr keep Jellyfin `onDownload=false` and `onUpgrade=false` so Media Medic is the sole gatekeeper triggering library refreshes.
- **Unified `/data` Root (TRaSH-Aligned):** Downloaders and `*Arr` containers share a single `${MEDIA_ROOT}:/data` mount for instant atomic moves.
- **Fast SSD Staging & Atomic Swap:** FFmpeg remuxes incompatible audio tracks (DTS/TrueHD-only releases) in `${STAGING_ROOT}:/staging` without re-encoding video, optionally keeps lossless tracks last, and swaps atomically while suppressing post-swap webhook loops.
- **Internal Docker DNS Everywhere:** All containers talk over `jellyserve_net` (`http://jellyfin:8096`, `http://radarr:7878`, `http://sonarr:8989`, `http://media-medic:3090`, etc.).
- **Native Prowlarr Watchdog:** Automatically tests active torrent indexers every 6 hours with a 15-second timeout, suspends hanging/Cloudflare-blocked trackers, syncs changes to `*Arr`, and keeps Usenet/pinned indexers protected.

---

## Services & Compose Profiles

Control which modules run via `COMPOSE_PROFILES` in `.env` (default: `core,arr,usenet,debrid`).

| Service | Port | Profile | Role |
|---|---:|---|---|
| **Media Medic** | `3090` | `core` | Gatekeeper, FFmpeg remux worker, Music Anomaly Auditor, Prowlarr Watchdog, Setup Wizard |
| **Jellyfin** | `8096` | `core` | Media server (strictly `/data/Movies`, `/data/TV`, `/data/Music`) |
| **Seerr** | `5055` | `arr` | Media discovery & request portal wired to Jellyfin, Radarr, Sonarr |
| **Sonarr** | `8989` | `arr` | TV series automation (`Season {season:00}` enforced) |
| **Radarr** | `7878` | `arr` | Movie automation |
| **Prowlarr** | `9696` | `arr` | Unified indexer manager for Usenet & torrents |
| **FlareSolverr** | `8191` | `arr` | Cloudflare challenge proxy for Prowlarr |
| **SABnzbd** | `8080` | `usenet` | Usenet downloader with instant `*Arr` completion hook |
| **RDT-Client** | `6500` | `debrid` | Real-Debrid / Premiumize / AllDebrid qBittorrent-compatible downloader |
| **Tracearr** *(opt)* | `3210` | `ops` | Jellyfin playback analytics |
| **Tugtainer** *(opt)* | `9412` | `ops` | Container update tracker (honors `dev.quenary.tugtainer.protected: "true"`) |

---

## Quick Start (5 Minutes)

### 1. Clone the Template
```bash
git clone https://github.com/GeneYuus/jellyserve-stack.git
cd jellyserve-stack
```

### 2. Bootstrap Directories & `.env`
**Linux / macOS:**
```bash
chmod +x scripts/setup.sh
./scripts/setup.sh
```

**Windows (PowerShell):**
```powershell
.\scripts\setup.ps1
```

Edit `.env` to set your timezone and paths (always use **forward slashes**, even on Windows, e.g. `D:/Media`).

### 3. Launch the Stack
```bash
# Default prebuilt GHCR image
docker compose up -d

# Or build Media Medic from local source checkout
docker compose -f docker-compose.yml -f compose.build-local.yml up -d --build

# Optional GPU acceleration overrides (Linux)
docker compose -f docker-compose.yml -f compose.gpu-intel.yml up -d
docker compose -f docker-compose.yml -f compose.gpu-nvidia.yml up -d
```

---

## Post-Boot Wiring (Automated via Media Medic)

1. **Jellyfin (`:8096`):** Create **Movies** (`/data/Movies`), **Shows** (`/data/TV`), and **Music** (`/data/Music`). Create an API key under **Dashboard → API Keys**.
2. **Prowlarr (`:9696`) + Downloaders (`:8080`, `:6500`):** Add your indexers and Usenet/Debrid credentials. Attach `sabnzbd-refresh-arr.py` in SABnzbd (`tv` & `movies` categories) and `/hooks/rdtclient-refresh-arr.sh` in RDT-Client for instant import triggers.
3. **One-Click Auto-Wire in Media Medic (`:3090` → Pipeline → Setup & Stack):** Enter your API keys, run **Audit Stack**, preview the **Dry-Run Diff**, and click **Auto-Wire Stack**. Media Medic automatically registers Sonarr/Radarr webhooks, locks down Jellyfin Gatekeeper compliance, normalizes `Season {season:00}`, and verifies `ARR_PATH_MAPS`.
4. **Seerr (`:5055`):** Connect `jellyfin:8096`, `radarr:7878` (`/data/Movies`), and `sonarr:8989` (`/data/TV`, **Enable Season Folders = ON**), then enable Telegram alerts under **Settings → Notifications → Telegram**.

---

## Verification (6-Point Full-Pipeline Smoke Test)

```bash
./scripts/verify.sh        # Linux / macOS
# or
.\scripts\verify.ps1       # Windows PowerShell
```

Checks: Stack Audit & Gatekeeper compliance, Seerr Docker DNS reachability, Prowlarr Watchdog dry-run, Download Bridge, `ARR_PATH_MAPS` writability, and a live synthetic H.264 + DTS Radarr webhook → FFmpeg staged remux → post-swap loop suppression → automatic cleanup.

---

## Operational Notes & Gotchas

- **Jellyfin v12.4+ Auth:** Always use `Authorization: MediaBrowser Token="<API_KEY>"` rather than standalone `X-Emby-Token`.
- **RDT-Client Database Path:** `rogerfar/rdtclient` persists its live SQLite DB at `${MEDIA_ROOT}/db/rdtclient.db` (inside `/data/db`). Back it up alongside `${CONFIG_ROOT}`.
- **FlareSolverr + Slow Trackers:** Cloudflared trackers (e.g., `1337x`, `RuTracker.org`) add 5–25s per interactive search because `*Arr` waits for the slowest enabled indexer. Give them lower priority (`45` vs. `1` for Usenet and `25` for fast torrents) and tag them with FlareSolverr.
- **No `host.docker.internal`:** Sonarr and Radarr reject unrecognized `Host` headers with `HTTP 400`. Always use Compose service names (`radarr`, `sonarr`, `jellyfin`, `media-medic`).
- **Publishing `media-medic` to GHCR:** Copy `docs/media-medic-ghcr-publish.yml` into `GeneYuus/media-medic/.github/workflows/docker-publish.yml` to automatically run all unit tests and publish multi-arch `ghcr.io/geneyuus/media-medic:latest` images on every push to `main`.
