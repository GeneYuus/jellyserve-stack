# Audit Handoff — 2026-12-28
- Container: media-medic | Up 27 seconds (healthy) | jellyserve-media-medic
- Staged patch: D:\Jellyserve\jellyserve-stack\patches\media-medic\notifications.py
- SHA256: D267BA6FE9E504C93C03CD0301C405D51BCE9B0C43D4996D2C125736F450EA38
- Backup: D:\Jellyserve\jellyserve-stack\backups\media-medic\notifications.py.bak.20261228-133001
- Bazarr episode route: /api/episodes?seriesid[]={id} (Bazarr 1.6.3)
- Bazarr standalone Telegram notifier: disabled (enabled=0)
- Pending tomorrow:
  1. Copy staged notifications.py into media-medic source repo / Dockerfile before rebuild.
  2. Ensure CONFIG_ROOT, MEDIA_ROOT, STAGING_ROOT, BAZARR_URL, BAZARR_API_KEY are set in .env before compose recreate.
  3. Re-test Sonarr/Radarr in Bazarr UI if SignalR badges still show DOWN.
