$ErrorActionPreference = "Stop"
Write-Host "=== Running 6-Point Full-Pipeline Smoke Test inside media-medic ===" -ForegroundColor Cyan
$py = @'
import json, os, shutil, sqlite3, subprocess, sys, time, urllib.request
from pathlib import Path

BASE = "http://127.0.0.1:3090"
SECRET = (os.environ.get("ARR_WEBHOOK_SECRET") or "").strip()
results = []

def check(name, ok, detail):
    results.append((name, bool(ok), str(detail)))
    print(f"  [{'PASS' if ok else 'FAIL'}] {name}: {detail}")

def api(method, path, body=None, headers=None, timeout=30):
    hdrs = dict(headers or {})
    data = json.dumps(body).encode("utf-8") if body is not None else None
    if data is not None:
        hdrs.setdefault("Content-Type", "application/json")
    req = urllib.request.Request(f"{BASE}{path}", data=data, headers=hdrs, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        raw = r.read().decode("utf-8", "replace")
        return r.status, (json.loads(raw) if raw.strip() else {})

# 1. Stack audit & Gatekeeper
try:
    _, audit = api("GET", "/api/stack/audit", timeout=20)
    svcs = audit.get("services", {})
    jf_m = ((svcs.get("jellyfin") or {}).get("virtual_folders") or {}).get("movies", {}).get("locations", [])
    jf_t = ((svcs.get("jellyfin") or {}).get("virtual_folders") or {}).get("tv", {}).get("locations", [])
    no_dl = all("/Downloads" not in p for p in (jf_m + jf_t))
    ok = (audit.get("overall_status") == "healthy") and bool(audit.get("gatekeeper_compliant")) and no_dl
    summary = ", ".join(f"{k}={v.get('status')}" for k, v in svcs.items() if isinstance(v, dict))
    check("Stack Audit & Gatekeeper", ok, f"{audit.get('overall_status')} | gatekeeper={audit.get('gatekeeper_compliant')} | {summary}")
except Exception as e:
    check("Stack Audit & Gatekeeper", False, e)

# 2. Seerr reachability over Docker DNS
try:
    with urllib.request.urlopen("http://seerr:5055/api/v1/status", timeout=8) as r:
        st = json.loads(r.read().decode("utf-8"))
        check("Seerr Container Reachable", r.status == 200, f"v{st.get('version')}")
except Exception as e:
    check("Seerr Container Reachable", False, e)

# 3. Native Prowlarr Watchdog (dry-run)
try:
    _, wd = api("POST", "/api/watchdog/prowlarr/run", {"dry_run": True}, timeout=45)
    check("Prowlarr Watchdog (dry-run)", True, f"tested={wd.get('tested_count', 0)} suspended={wd.get('suspended_count', 0)}")
except Exception as e:
    check("Prowlarr Watchdog (dry-run)", False, e)

# 4. Download Bridge
try:
    _, dl = api("GET", "/api/pipeline/downloads", timeout=15)
    check("Download Bridge", True, f"active={dl.get('active_count', 0)} completed={dl.get('completed_count', 0)}")
except Exception as e:
    check("Download Bridge", False, e)

# 5. Path-Map translation
try:
    _, pm_m = api("POST", "/api/stack/path-maps/test", {"path": "/data/Movies/_smoke_check.mkv"})
    _, pm_t = api("POST", "/api/stack/path-maps/test", {"path": "/data/TV/_smoke_check.mkv"})
    pm_ok = bool(pm_m.get("writable", pm_m.get("ok"))) and bool(pm_t.get("writable", pm_t.get("ok")))
    check("Path-Map Translation", pm_ok, f"movies->{pm_m.get('mapped_path')} | tv->{pm_t.get('mapped_path')}")
except Exception as e:
    check("Path-Map Translation", False, e)

# 6. Synthetic E2E Webhook -> Staged Remux -> Loop Guard -> Cleanup
test_dir = Path("/media/movies/_mm_pipeline_smoke_test")
test_file = test_dir / "Pipeline Smoke Test (2026).mkv"
arr_path = "/data/Movies/_mm_pipeline_smoke_test/Pipeline Smoke Test (2026).mkv"
try:
    test_dir.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-f", "lavfi", "-i", "testsrc=duration=2:size=320x240:rate=24",
        "-f", "lavfi", "-i", "sine=frequency=440:duration=2",
        "-c:v", "libx264", "-pix_fmt", "yuv420p",
        "-c:a", "dca", "-strict", "-2",
        "-metadata:s:a:0", "language=eng",
        str(test_file),
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        cmd[cmd.index("dca"):cmd.index("dca")+3] = ["flac"]
        proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed: {proc.stderr.strip()}")

    wh_headers = {"X-MM-Webhook-Secret": SECRET} if SECRET else {}
    payload = {
        "eventType": "Download",
        "isUpgrade": False,
        "movie": {
            "id": 999999,
            "title": "Pipeline Smoke Test",
            "year": 2026,
            "folderPath": "/data/Movies/_mm_pipeline_smoke_test",
            "originalLanguage": {"id": 1, "name": "English"},
        },
        "movieFile": {
            "id": 999999,
            "relativePath": "Pipeline Smoke Test (2026).mkv",
            "path": arr_path,
            "quality": "Bluray-1080p",
        },
    }
    wh_status, wh_resp = api("POST", "/api/webhooks/radarr", payload, headers=wh_headers, timeout=20)
    job_id = wh_resp.get("auto_remux_job_id") or wh_resp.get("job_id")
    final_state = None
    if job_id:
        deadline = time.time() + 45
        while time.time() < deadline:
            _, j = api("GET", f"/api/video/jobs/{job_id}", timeout=10)
            st = str(j.get("status") or "").lower()
            if st in ("completed", "succeeded", "ready", "failed", "cancelled", "error"):
                final_state = st
                break
            time.sleep(1.5)

    _, loop_dl = api("POST", "/api/webhooks/radarr", payload, headers=wh_headers, timeout=15)
    _, loop_rn = api("POST", "/api/webhooks/radarr", {**payload, "eventType": "Rename"}, headers=wh_headers, timeout=15)
    e2e_ok = (
        wh_status in (200, 202)
        and job_id is not None
        and final_state in ("completed", "succeeded", "ready")
        and bool(loop_dl.get("loop_suppressed"))
        and bool(loop_rn.get("loop_suppressed"))
    )
    check("Synthetic E2E Remux & Loop Guard", e2e_ok, f"job={job_id} state={final_state} loops=({loop_dl.get('loop_suppressed')},{loop_rn.get('loop_suppressed')})")
except Exception as e:
    check("Synthetic E2E Remux & Loop Guard", False, e)
finally:
    shutil.rmtree(test_dir, ignore_errors=True)
    db_path = os.environ.get("MEDIA_MEDIC_DB_PATH") or "/data/media_medic.db"
    if Path(db_path).exists():
        conn = sqlite3.connect(db_path)
        conn.execute("DELETE FROM video_files WHERE path LIKE '%_mm_pipeline_smoke_test%'")
        conn.commit()
        conn.close()
    try:
        from backend.video_worker import trigger_jellyfin_video_refresh
        trigger_jellyfin_video_refresh(scope="movies")
    except Exception:
        pass

passed = sum(1 for _, ok, _ in results if ok)
print(f"\n=== SCORECARD: {passed}/{len(results)} PASSED ===")
sys.exit(0 if passed == len(results) else 1)

'@
($py -replace "`r", "") | docker exec -i media-medic python3 -
if ($LASTEXITCODE -ne 0) { throw "Pipeline smoke test failed." }
