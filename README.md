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

<h2>Flow</h2>
<pre><code>Seerr -&gt; [X-Media-Medic-Secret] -&gt; Media Medic (:3090)
  -&gt; gate: AUTO_{MOVIE,TV}_PROFILES=4,6 (profile 1 manual-only)
  -&gt; Radarr / Sonarr -&gt; Delay Profile 1 (torrent=true, usenet=false)
  -&gt; Prowlarr (addOnly) -&gt; RDT-Client (active) | SABnzbd (standby)
  -&gt; probe, remux &amp; atomic swap -&gt; Telegram trace card</code></pre>

<h2>Services</h2>
<table>
  <thead>
    <tr><th>Role</th><th>Service</th><th>Guardrail</th></tr>
  </thead>
  <tbody>
    <tr><td>Requests</td><td><a href="https://github.com/seerr-team/seerr">Seerr</a></td><td>Authenticated webhooks; auto profiles 4,6</td></tr>
    <tr><td>Orchestrator</td><td><a href="https://github.com/GeneYuus/media-medic">Media Medic</a></td><td>Traces, 24-check doctor, remux &amp; swap</td></tr>
    <tr><td>Movies</td><td><a href="https://github.com/Radarr/Radarr">Radarr</a></td><td>Delay profile 1 torrent-only</td></tr>
    <tr><td>TV</td><td><a href="https://github.com/Sonarr/Sonarr">Sonarr</a></td><td>Delay profile 1 torrent-only</td></tr>
    <tr><td>Indexers</td><td><a href="https://github.com/Prowlarr/Prowlarr">Prowlarr</a></td><td>addOnly sync keeps search flags stable</td></tr>
    <tr><td>Subtitles</td><td><a href="https://github.com/morpheus65535/bazarr">Bazarr</a></td><td>Subtitle automation</td></tr>
    <tr><td>Playback</td><td><a href="https://github.com/jellyfin/jellyfin">Jellyfin</a></td><td>Library refresh &amp; streaming</td></tr>
    <tr><td>Torrents</td><td><a href="https://github.com/rogerfar/rdt-client">RDT-Client</a></td><td>Active download client</td></tr>
    <tr><td>Usenet</td><td><a href="https://github.com/sabnzbd/sabnzbd">SABnzbd</a></td><td>Standby; blocked by enableUsenet=false</td></tr>
  </tbody>
</table>

<h2>Doctor &amp; Parity</h2>
<ul>
  <li>GET /api/doctor audits mounts, staging, downloaders, and webhook parity; POST /api/doctor/sync-arr-webhooks repairs drift.</li>
  <li>python3 scripts/verify_arr_parity.py checks delay profile 1 and active torrent indexers.</li>
</ul>
</div>
