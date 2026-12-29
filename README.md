<div style="font-family: Arial, Helvetica, sans-serif;">

<h1>Jellyserve</h1>
<p>A self-hosted media stack with extra guardrails so automated requests do not create duplicate grabs, broken mounts, or messy configs.</p>

<h2>How a Request Moves</h2>
<pre><code>1. Request arrives in Seerr
2. Signed webhook hits Media Medic (:3090)
3. Profiles 4 and 6 can auto-search; profile 1 stays manual-only
4. Radarr or Sonarr searches with Delay Profile 1 (torrents on, Usenet off)
5. Prowlarr (addOnly) keeps indexer search flags from drifting
6. RDT-Client handles active torrents; SABnzbd stays on standby
7. Media Medic verifies, remuxes, swaps files, and updates Telegram</code></pre>

<h2>Services</h2>
<table>
  <thead>
    <tr><th>Service</th><th>What It Does</th><th>Rule in This Stack</th></tr>
  </thead>
  <tbody>
    <tr><td><a href="https://github.com/seerr-team/seerr">Seerr</a></td><td>Request portal (:5055)</td><td>Sends webhooks with X-Media-Medic-Secret</td></tr>
    <tr><td><a href="https://github.com/GeneYuus/media-medic">Media Medic</a></td><td>Pipeline coordinator (:3090)</td><td>Tracks jobs, runs health checks, handles remux and swap</td></tr>
    <tr><td><a href="https://github.com/Radarr/Radarr">Radarr</a></td><td>Movie manager (:7878)</td><td>Uses Delay Profile 1 (torrent-only)</td></tr>
    <tr><td><a href="https://github.com/Sonarr/Sonarr">Sonarr</a></td><td>TV manager (:8989)</td><td>Uses Delay Profile 1 (torrent-only)</td></tr>
    <tr><td><a href="https://github.com/Prowlarr/Prowlarr">Prowlarr</a></td><td>Indexer sync (:9696)</td><td>Uses addOnly sync so search flags stay predictable</td></tr>
    <tr><td><a href="https://github.com/morpheus65535/bazarr">Bazarr</a></td><td>Subtitles (:6767)</td><td>Fetches subtitles after imports</td></tr>
    <tr><td><a href="https://github.com/jellyfin/jellyfin">Jellyfin</a></td><td>Media server (:8096)</td><td>Refreshes libraries and streams playback</td></tr>
    <tr><td><a href="https://github.com/rogerfar/rdt-client">RDT-Client</a></td><td>Torrent client</td><td>Active downloader for approved torrent grabs</td></tr>
    <tr><td><a href="https://github.com/sabnzbd/sabnzbd">SABnzbd</a></td><td>Usenet client</td><td>Standby only; blocked by enableUsenet=false</td></tr>
  </tbody>
</table>

<h2>Checks &amp; Docs</h2>
<ul>
  <li><a href="./docs/SEERR_ARR_PIPELINE.md">Pipeline Spec</a> — deeper walkthrough of webhooks, paths, and traces.</li>
  <li><a href="./llms.txt">llms.txt</a> — concise machine-readable summary of the repo.</li>
  <li>GET /api/doctor — 24-point check for mounts, staging, downloaders, and webhooks; POST /api/doctor/sync-arr-webhooks repairs drift.</li>
  <li>python3 scripts/verify_arr_parity.py — compares Radarr and Sonarr config.xml against expected guardrails.</li>
</ul>

</div>
