<div align="center" style="font-family: Arial, Helvetica, sans-serif;">

<h1>Jellyserve - Gatekeeper-Hardened Self-Hosted Media Pipeline</h1>
<p>
  <a href="https://geneyuus.github.io/jellyserve-stack/">Live Demo</a> &bull;
  <a href="./docs/SEERR_ARR_PIPELINE.md">Pipeline Spec</a> &bull;
  <a href="./llms.txt">llms.txt</a> &bull;
  <a href="./scripts/verify_arr_parity.py">Parity Check</a>
</p>
</div>

<div style="font-family: Arial, Helvetica, sans-serif;">

<p>End-to-end request-to-playback pipeline combining webhook authentication, profile gating, torrent-only delay guardrails, Prowlarr addOnly sync, and SQLite/Telegram trace cards.</p>

<h2>Event Flow</h2>
<pre><code>Seerr (MEDIA_APPROVED / MEDIA_AUTO_APPROVED)
  -&gt; [X-Media-Medic-Secret] Media Medic (:3090/api/webhooks/seerr)
  -&gt; SQLite trace + Telegram card (pipeline_traces, telegram_trace_messages)
  -&gt; Gate: AUTO_{MOVIE,TV}_PROFILES=4,6 (manual profile 1 skipped)
  -&gt; Radarr / Sonarr (MoviesSearch / SeriesSearch)
  -&gt; Delay Profile 1 (enableTorrent=true, enableUsenet=false)
  -&gt; Prowlarr sync (addOnly; healthy torrents auto=true, 1337x &amp; NZBgeek off)
  -&gt; RDT-Client (active) | SABnzbd (standby)
  -&gt; ffprobe, remux, atomic swap &amp; Jellyfin refresh -&gt; Telegram final card</code></pre>

<h2>Services &amp; Repositories</h2>
<table>
  <thead>
    <tr><th>Role</th><th>Service</th><th>Port / Mode</th><th>Guardrails &amp; Notes</th></tr>
  </thead>
  <tbody>
    <tr><td>Request UI</td><td><a href="https://github.com/seerr-team/seerr">Seerr</a></td><td>:5055</td><td>Sends X-Media-Medic-Secret; auto profiles 4,6</td></tr>
    <tr><td>Orchestrator</td><td><a href="https://github.com/GeneYuus/media-medic">Media Medic</a></td><td>:3090</td><td>Webhook dedupe, traces, 24-check doctor, remux &amp; swap</td></tr>
    <tr><td>Movies</td><td><a href="https://github.com/Radarr/Radarr">Radarr</a></td><td>:7878</td><td>Delay profile 1 torrent-only; auto search on healthy torrents</td></tr>
    <tr><td>TV</td><td><a href="https://github.com/Sonarr/Sonarr">Sonarr</a></td><td>:8989</td><td>Delay profile 1 torrent-only; auto search on healthy torrents</td></tr>
    <tr><td>Indexers</td><td><a href="https://github.com/Prowlarr/Prowlarr">Prowlarr</a></td><td>:9696</td><td>addOnly sync prevents search-flag drift</td></tr>
    <tr><td>Subtitles</td><td><a href="https://github.com/morpheus65535/bazarr">Bazarr</a></td><td>:6767</td><td>Subtitle automation after import</td></tr>
    <tr><td>Playback</td><td><a href="https://github.com/jellyfin/jellyfin">Jellyfin</a></td><td>:8096</td><td>Library refresh &amp; direct-play streaming</td></tr>
    <tr><td>Torrents</td><td><a href="https://github.com/rogerfar/rdt-client">RDT-Client</a></td><td>Active</td><td>Primary download client (e.g., Vidocq 2001 trace:63)</td></tr>
    <tr><td>Usenet</td><td><a href="https://github.com/sabnzbd/sabnzbd">SABnzbd</a></td><td>Standby</td><td>Gated off by delay profile 1 (enableUsenet=false)</td></tr>
  </tbody>
</table>

<h2>Indexer Parity Baseline</h2>
<table>
  <thead>
    <tr><th>Service</th><th>Auto Search Enabled</th><th>Kept Off</th><th>Expected Health Notes</th></tr>
  </thead>
  <tbody>
    <tr><td><a href="https://github.com/Radarr/Radarr">Radarr</a></td><td>EXT Torrents, Knaben, RuTracker.org, SkTorrent.org, YTS</td><td>1337x, NZBgeek</td><td>IndexerRssCheck, IndexerStatusCheck (1337x)</td></tr>
    <tr><td><a href="https://github.com/Sonarr/Sonarr">Sonarr</a></td><td>EXT Torrents, Knaben, RuTracker.org, SkTorrent.org</td><td>1337x, LimeTorrents, NZBgeek</td><td>IndexerRssCheck</td></tr>
  </tbody>
</table>

<h2>Guardrails, Doctor &amp; Verification</h2>
<ul>
  <li>Auth &amp; gating: set MM_WEBHOOK_SECRET and AUTO_{MOVIE,TV}_PROFILES=4,6 in .env; keep manual profile 1 excluded from auto-search.</li>
  <li>Pipeline doctor: GET /api/doctor audits mounts, staging topology, downloaders, and webhook parity; POST /api/doctor/sync-arr-webhooks repairs drift.</li>
  <li>Parity CLI: python3 scripts/verify_arr_parity.py validates delay profile 1 and active torrent indexers against Radarr and Sonarr config.xml.</li>
  <li>Hygiene: prune synthetic smoke traces (such as 999001) and dedupe rows before leaving a clean trace history.</li>
</ul>

</div>
