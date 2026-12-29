#!/usr/bin/env python3
"""
Media Medic ΓÇö Portable SABnzbd Completion Hook (Pass 11)
Zero Sonarr/Radarr API keys required. Pings Media Medic on download completion.
Optional auth: set MM_WEBHOOK_SECRET in SABnzbd's container environment.
"""
import json
import os
import sys
import urllib.request

MM_ENDPOINT = os.environ.get("MM_DOWNLOAD_COMPLETE_URL", "http://media-medic:3090/api/pipeline/download-complete").strip()
MM_WEBHOOK_SECRET = os.environ.get("MM_WEBHOOK_SECRET", "").strip()


def main() -> int:
    status = os.environ.get("SAB_STATUS") or (sys.argv[7] if len(sys.argv) > 7 else "0")
    if str(status).strip() not in {"", "0", "completed", "Completed"}:
        return 0

    nzo_id = os.environ.get("SAB_NZO_ID") or (sys.argv[2] if len(sys.argv) > 2 else "")
    title = os.environ.get("SAB_FINAL_NAME") or (sys.argv[3] if len(sys.argv) > 3 else "")
    category = os.environ.get("SAB_CAT") or (sys.argv[5] if len(sys.argv) > 5 else "")

    payload = json.dumps(
        {
            "client": "sabnzbd",
            "external_id": nzo_id or title,
            "title": title,
            "category": category,
            "status": "completed",
        }
    ).encode("utf-8")

    headers = {
        "Content-Type": "application/json",
        "Accept": "application/json",
    }
    if MM_WEBHOOK_SECRET:
        headers["X-MM-Webhook-Secret"] = MM_WEBHOOK_SECRET

    req = urllib.request.Request(MM_ENDPOINT, data=payload, headers=headers, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=10) as resp:
            print(f"Media Medic notified (HTTP {resp.status})")
    except Exception as exc:
        print(f"Media Medic notification warning: {exc}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
