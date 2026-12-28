Staged from live container media-medic (/app/backend/notifications.py) on 2026-12-28.
Before next image rebuild:
- Copy 
otifications.py into the media-medic source repo / Dockerfile backend path.
- Ensure .env / compose defines: CONFIG_ROOT, MEDIA_ROOT, STAGING_ROOT, BAZARR_URL, BAZARR_API_KEY.
- Optional: set BAZARR_MUX_SIDECARS=1 only if you want post-remux sidecar muxing.
