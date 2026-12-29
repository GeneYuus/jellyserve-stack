<div align="center" style="font-family: Arial, Helvetica, sans-serif;">

# <span style="font-family: Arial, Helvetica, sans-serif;">Jellyserve - Gatekeeper-Hardened Self-Hosted Media Pipeline</span>

<p style="font-family: Arial, Helvetica, sans-serif;">
  <a href="https://geneyuus.github.io/jellyserve-stack/"><strong>Live Interactive Demo</strong></a> &bull;
  <a href="./docs/SEERR_ARR_PIPELINE.md">Pipeline Spec</a> &bull;
  <a href="./llms.txt">llms.txt</a> &bull;
  <a href="./scripts/verify_arr_parity.py">Parity Check</a>
</p>

<p>
  <a href="https://github.com/GeneYuus/media-medic"><img alt="Media Medic" src="https://img.shields.io/badge/Media%20Medic-orchestrator-0ea5e9?style=flat-square"></a>
  <a href="https://github.com/rogerfar/rdt-client"><img alt="RDT-Client" src="https://img.shields.io/badge/RDT--Client-active%20torrent-22c55e?style=flat-square"></a>
  <a href="https://github.com/sabnzbd/sabnzbd"><img alt="SABnzbd" src="https://img.shields.io/badge/SABnzbd-standby%20usenet-f59e0b?style=flat-square"></a>
</p>

</div>

<div style="font-family: Arial, Helvetica, sans-serif;">

> **Live Preview:** Open the <a href="https://geneyuus.github.io/jellyserve-stack/">GitHub Pages Demo</a> (<code>docs/index.html</code>) to inspect profile gating, webhook auth, and <a href="https://github.com/sabnzbd/sabnzbd">SABnzbd</a> standby routing interactively.

## Services &amp; Repositories

| Role | Service | Notes |
| :--- | :--- | :--- |
| Request UI | <a href="https://github.com/seerr-team/seerr">Seerr</a> | Sends <code>X-Media-Medic-Secret</code> webhooks; auto profiles <code>4,6</code> |
| Orchestrator | <a href="https://github.com/GeneYuus/media-medic">Media Medic</a> | Traces, Telegram cards, remux &amp; atomic swap |
| Movies | <a href="https://github.com/Radarr/Radarr">Radarr</a> | Delay profile 1 torrent-only; auto search on healthy torrents |
| TV | <a href="https://github.com/Sonarr/Sonarr">Sonarr</a> | Delay profile 1 torrent-only; auto search on healthy torrents |
| Indexers | <a href="https://github.com/Prowlarr/Prowlarr">Prowlarr</a> | <code>addOnly</code> sync to prevent search-flag drift |
| Subtitles | <a href="https://github.com/morpheus65535/bazarr">Bazarr</a> | Subtitle automation |
| Media Server | <a href="https://github.com/jellyfin/jellyfin">Jellyfin</a> | Playback &amp; library refresh |
| Torrents | <a href="https://github.com/rogerfar/rdt-client">RDT-Client</a> | Active download client |
| Usenet (Standby) | <a href="https://github.com/sabnzbd/sabnzbd">SABnzbd</a> | Gated off by delay profile 1 (<code>enableUsenet=false</code>) |

## Event Flow

```text
Seerr -> [X-Media-Medic-Secret] -> Media Medic (:3090)
  -> trace + Telegram card
  -> gate: AUTO_{MOVIE,TV}_PROFILES=4,6 (manual 1 skipped)
  -> Radarr/Sonarr -> Delay Profile 1 (torrent=true, usenet=false)
  -> Prowlarr (addOnly) -> RDT-Client (active) | SABnzbd (standby)
  -> remux/refresh -> Telegram final card
```

## Pipeline Stages

<table>
  <thead>
    <tr><th>Stage</th><th>Service</th><th>Action</th><th>Guardrail / Notes</th></tr>
  </thead>
  <tbody>
    <tr><td>**1**</td><td>**[Seerr](https://github.com/seerr-team/seerr)** (`:5055`)</td><td>Approved request fires `POST /api/webhooks/seerr` (`1/6 requested`)</td><td>Profile-gated auto-search only for `MEDIA_MEDIC_SEERR_AUTO_{MOVIE,TV}_PROFILES`; manual profiles wait for interactive selection</td></tr>
    <tr><td>**2**</td><td>**[Prowlarr](https://github.com/Prowlarr/Prowlarr)** (`:9696`) + **FlareSolverr** (`:8191`)</td><td>Indexer queries; [Media Medic](https://github.com/GeneYuus/media-medic) Watchdog sweeps every 6h (`15s` timeout)</td><td>Auto-suspends hanging torrent trackers while protecting Usenet (`NZBgeek`)</td></tr>
    <tr><td>**3**</td><td>**[Radarr](https://github.com/Radarr/Radarr)** (`:7878`) / **[Sonarr](https://github.com/Sonarr/Sonarr)** (`:8989`) - Grab</td><td>Dispatches release to downloader (`1/6 grabbed`)</td><td>Correlates `downloadId` + `tmdbId`/`tvdbId` onto the existing [Seerr](https://github.com/seerr-team/seerr) trace</td></tr>
    <tr><td>**4**</td><td>**[SABnzbd](https://github.com/sabnzbd/sabnzbd)** (`:8080`) / **[RDT-Client](https://github.com/rogerfar/rdt-client)** (`:6500`)</td><td>Downloads on SSD `/staging/{sabnzbd,rdtclient}` (`2/6 downloading -> downloaded`)</td><td>Download Bridge polls live `%`; read-only `/hooks:ro` triggers `POST /api/hooks/download-complete` -> `RefreshMonitoredDownloads`</td></tr>
    <tr><td>**5**</td><td>**[Radarr](https://github.com/Radarr/Radarr) / [Sonarr](https://github.com/Sonarr/Sonarr)** - Import</td><td>Moves `/staging/*` -> `/data/{Movies,TV}` and fires webhook (`3/6 imported`)</td><td>`Media Medic` webhook: `onDownload=True, onUpgrade=True, onRename=False`; native [Jellyfin](https://github.com/jellyfin/jellyfin) Connect: `onDownload=False, onUpgrade=False, onRename=True`</td></tr>
    <tr><td>**6**</td><td>**[Media Medic](https://github.com/GeneYuus/media-medic)** (`:3090`) - Probe & Remux</td><td>Translates `ARR_PATH_MAPS`, probes via `ffprobe`, checks `mtime_ns` loop guard (`4/6 remuxing`)</td><td>Enforces `C_MIN_FREE_GB` / `D_MIN_FREE_GB` disk circuit breaker; `DIRECT_PLAY_READY` skips Step 7</td></tr>
    <tr><td>**7**</td><td>**[Media Medic](https://github.com/GeneYuus/media-medic)** - Atomic Swap</td><td>Pre-swap integrity + duration gate -> off-drive backup -> `.mm.part` SHA-256 replace (`5/6 swapping`)</td><td>Streams live Backup/Write `%` + MB/s; wipes `/remux-work/<job_id>` to 0 bytes; active swaps immune to stale-trace watchdog</td></tr>
    <tr><td>**8**</td><td>**[Jellyfin](https://github.com/jellyfin/jellyfin)** (`:8096`)</td><td>[Media Medic](https://github.com/GeneYuus/media-medic) triggers explicit library refresh (`6/6 ready`)</td><td>Uses `Authorization: MediaBrowser Token="..."` + safe missing-file pruning (`HTTP 204`)</td></tr>
    <tr><td>**9**</td><td>**[Bazarr](https://github.com/morpheus65535/bazarr)** (`:6767`)</td><td>Syncs via [Sonarr](https://github.com/Sonarr/Sonarr)/[Radarr](https://github.com/Radarr/Radarr) SignalR; queried on terminal remux completion</td><td>Uses env `BAZARR_URL` + `BAZARR_API_KEY`; standalone [Bazarr](https://github.com/morpheus65535/bazarr) Telegram notifier stays disabled</td></tr>
    <tr><td>**10**</td><td>**Telegram / ntfy / Discord** & **Tracearr**</td><td>Single live-editing card per `trace_id` (`1/6`-`6/6`, auto-close `#active`)</td><td>Passive analytics via Tracearr; Music Curator & `/control4` backups remain isolated</td></tr>
  </tbody>
</table>

## Media Medic Capabilities (Passes 12-18)

- **24-Check Pipeline Doctor (<code>GET /api/doctor</code>):** Audits <a href="https://github.com/Sonarr/Sonarr">Sonarr</a>, <a href="https://github.com/Radarr/Radarr">Radarr</a>, <a href="https://github.com/jellyfin/jellyfin">Jellyfin</a>, <a href="https://github.com/morpheus65535/bazarr">Bazarr</a>, <a href="https://github.com/Prowlarr/Prowlarr">Prowlarr</a>, mount writability, <code>/staging</code> topology, downloader heartbeats, and webhook parity - with one-click repair (<code>POST /api/doctor/sync-arr-webhooks</code>).
- **Parity Verification:** Run <code>python3 scripts/verify_arr_parity.py</code> against your <a href="https://github.com/Radarr/Radarr">Radarr</a> and <a href="https://github.com/Sonarr/Sonarr">Sonarr</a> <code>config.xml</code> files.

</div>
