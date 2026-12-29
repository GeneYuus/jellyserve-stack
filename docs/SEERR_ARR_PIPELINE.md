# Seerr -> Media Medic -> *Arr Pipeline

## Event Flow
```text
Seerr (MEDIA_APPROVED / MEDIA_AUTO_APPROVED)
  -> [X-Media-Medic-Secret] Media Medic (:3090/api/webhooks/seerr)
  -> Trace & Telegram card (pipeline_traces, telegram_trace_messages)
  -> Profile gate: MEDIA_MEDIC_SEERR_AUTO_{MOVIE,TV}_PROFILES=4,6 (profile 1 manual-only)
  -> Radarr / Sonarr (MoviesSearch / SeriesSearch)
  -> Delay Profile 1 (enableTorrent=true, enableUsenet=false)
  -> Prowlarr sync (addOnly; healthy torrents auto=true, 1337x & NZBgeek off)
  -> RDT-Client -> remux/refresh -> Telegram final state
```

## Verified Config (2026-12-29)
- Auth: MM_WEBHOOK_SECRET in D:\Jellyserve\.env; Seerr sends X-Media-Medic-Secret to [http://host.docker.internal:3090/api/webhooks/seerr](http://host.docker.internal:3090/api/webhooks/seerr).
- Auto profiles: MEDIA_MEDIC_SEERR_AUTO_MOVIE_PROFILES=4,6 and MEDIA_MEDIC_SEERR_AUTO_TV_PROFILES=4,6.
- Delay profile 1: enableTorrent=true, enableUsenet=false (Radarr & Sonarr).
- Prowlarr sync: syncLevel=addOnly on Radarr (1) and Sonarr (2).

## Indexer Parity
| Service | Auto Search Enabled | Kept Off | Health Notes |
| :--- | :--- | :--- | :--- |
| Radarr | EXT Torrents, Knaben, RuTracker.org, SkTorrent.org, YTS | 1337x, NZBgeek | IndexerRssCheck, IndexerStatusCheck (1337x) |
| Sonarr | EXT Torrents, Knaben, RuTracker.org, SkTorrent.org | 1337x, LimeTorrents, NZBgeek | IndexerRssCheck |

## Smoke & Cleanup
- Synthetic Smoke Test Film (999001) and dedupe rows pruned from Media Medic SQLite.
- seerr, radarr, and sonarr webhooks verified at HTTP 200.
- Live ref: Vidocq (2001) (tmdb:9597, trace:63) queued on RDT-Client-Movies (trace:64, usenet=0).
