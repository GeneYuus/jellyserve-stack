# Seerr -> Media Medic -> Arr Pipeline

```text
Seerr -> [X-Media-Medic-Secret] -> Media Medic (:3090)
  -> trace + Telegram card
  -> gate: AUTO_{MOVIE,TV}_PROFILES=4,6 (manual 1 skipped)
  -> Radarr/Sonarr search -> Delay Profile 1 (torrent=true, usenet=false)
  -> Prowlarr (addOnly; healthy torrents auto=true; 1337x & NZBgeek off)
  -> RDT-Client -> remux/refresh -> Telegram final card
```

- Auth: `MM_WEBHOOK_SECRET` in `<STACK_ROOT>/.env`; Seerr posts to `http://host.docker.internal:3090/api/webhooks/seerr`.
- Parity: Radarr auto (`EXT Torrents`, `Knaben`, `RuTracker.org`, `SkTorrent.org`, `YTS`); Sonarr auto (`EXT Torrents`, `Knaben`, `RuTracker.org`, `SkTorrent.org`).
- Hygiene: synthetic `Smoke Test Film` (`999001`) pruned; `Vidocq (2001)` (`tmdb:9597`) verified.
