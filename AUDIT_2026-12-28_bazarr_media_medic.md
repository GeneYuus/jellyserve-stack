# Audit Handoff — 2026-12-28
- Container: media-medic | Up 2 minutes (healthy) | jellyserve-media-medic
- Staged patch: D:\Jellyserve\jellyserve-stack\patches\media-medic\notifications.py
- SHA256: D267BA6FE9E504C93C03CD0301C405D51BCE9B0C43D4996D2C125736F450EA38
- Placed targets: none discovered outside stack patches/backups
- Env check: .env not found at D:\Jellyserve\jellyserve-stack\.env
- Bazarr episode route: /api/episodes?seriesid[]={id} (Bazarr 1.6.3)
- Bazarr standalone Telegram notifier: disabled (enabled=0)
- Pending tomorrow:
  1. Copy patches/media-medic/notifications.py into the media-medic source repo / Dockerfile before rebuild.
  2. Confirm CONFIG_ROOT, MEDIA_ROOT, STAGING_ROOT, BAZARR_URL, and BAZARR_API_KEY in .env before compose recreate.
  3. Re-test Sonarr/Radarr in Bazarr UI if SignalR badges still show DOWN.
  4. Review ackups/ and hook scripts (scripts/hooks/*.sh) for .gitignore / secret hygiene.

## Location Inventory Reference
- Full scan: patches/media-medic/LOCATIONS_INVENTORY.txt
