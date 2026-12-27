#!/usr/bin/env python3
"""
Portable SABnzbd post-processing hook.
Spawns a detached 2-second delayed RefreshMonitoredDownloads trigger to Sonarr/Radarr
so *Arr imports immediately after unpack instead of waiting on the 60s poll timer.

Reads SONARR_URL, SONARR_API_KEY, RADARR_URL, RADARR_API_KEY from container environment.
"""
import json
import os
import subprocess
import sys
import time
import urllib.request


def trigger(url: str, api_key: str) -> None:
    if not url or not api_key:
        return
    req = urllib.request.Request(
        f"{url.rstrip('/')}/api/v3/command",
        data=json.dumps({"name": "RefreshMonitoredDownloads"}).encode("utf-8"),
        headers={"X-Api-Key": api_key, "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            print(f"[refresh-arr] {url} -> HTTP {resp.status}")
    except Exception as exc:
        print(f"[refresh-arr] {url} -> WARN: {exc}", file=sys.stderr)


def main() -> int:
    if "--delayed-worker" in sys.argv:
        time.sleep(2)
        category = (os.environ.get("SAB_CAT") or "").lower()
        sonarr_url = os.environ.get("SONARR_URL", "http://sonarr:8989")
        sonarr_key = os.environ.get("SONARR_API_KEY", "").strip()
        radarr_url = os.environ.get("RADARR_URL", "http://radarr:7878")
        radarr_key = os.environ.get("RADARR_API_KEY", "").strip()

        if "tv" in category or "sonarr" in category:
            trigger(sonarr_url, sonarr_key)
        elif "movie" in category or "radarr" in category:
            trigger(radarr_url, radarr_key)
        else:
            trigger(sonarr_url, sonarr_key)
            trigger(radarr_url, radarr_key)
        return 0

    # SABnzbd passes category as argv[5] when invoked as a post-processing script
    env = os.environ.copy()
    if len(sys.argv) > 5 and sys.argv[5]:
        env["SAB_CAT"] = sys.argv[5]

    subprocess.Popen(
        [sys.executable, __file__, "--delayed-worker"],
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    print("Queued instant RefreshMonitoredDownloads trigger (2s delay).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
