$ErrorActionPreference = "Continue"

function Get-ArrApiKey([string]$container) {
    return (docker exec $container sh -c "tr -d '\r\n' < /config/config.xml | sed -n 's/.*<ApiKey>\([^<]*\)<\/ApiKey>.*/\1/p'").Trim()
}

Write-Host "=== 1. PROWLARR SYNC LEVELS ===" -ForegroundColor Cyan
$pKey = Get-ArrApiKey "prowlarr"
$pApps = @((Invoke-WebRequest -UseBasicParsing -Headers @{ "X-Api-Key" = $pKey } -Uri "http://127.0.0.1:9696/api/v1/applications" -TimeoutSec 10).Content | ConvertFrom-Json)
$pApps | ForEach-Object {
    [PSCustomObject]@{ Id = $_.id; Name = $_.name; Enabled = $_.enable; SyncLevel = $_.syncLevel }
} | Format-Table -AutoSize

Write-Host "=== 2. SONARR INDEXERS ===" -ForegroundColor Cyan
$sKey = Get-ArrApiKey "sonarr"
$sIdx = @((Invoke-WebRequest -UseBasicParsing -Headers @{ "X-Api-Key" = $sKey } -Uri "http://127.0.0.1:8989/api/v3/indexer" -TimeoutSec 10).Content | ConvertFrom-Json)
$sIdx | ForEach-Object {
    [PSCustomObject]@{ Name = $_.name; RSS = $_.enableRss; Auto = $_.enableAutomaticSearch; Interactive = $_.enableInteractiveSearch }
} | Format-Table -AutoSize

Write-Host "=== 3. SONARR QUALITY PROFILES ===" -ForegroundColor Cyan
$sQp = @((Invoke-WebRequest -UseBasicParsing -Headers @{ "X-Api-Key" = $sKey } -Uri "http://127.0.0.1:8989/api/v3/qualityprofile" -TimeoutSec 10).Content | ConvertFrom-Json)
$sQp | ForEach-Object {
    [PSCustomObject]@{ Id = $_.id; Name = $_.name }
} | Format-Table -AutoSize

Write-Host "=== 4. MEDIA-MEDIC ENV SANITY ===" -ForegroundColor Cyan
docker exec media-medic sh -c "env" |
    Select-String -Pattern "^MEDIA_MEDIC_SEERR|^TELEGRAM_CHAT_ID|^TELEGRAM_BOT_TOKEN" |
    ForEach-Object {
        $parts = $_.Line -split "=", 2
        if ($parts[0] -eq "TELEGRAM_BOT_TOKEN") {
            "{0} = [REDACTED len={1}]" -f $parts[0], $parts[1].Length
        } else {
            "{0} = '{1}' (len={2}, trailing_n={3}, has_CR={4})" -f $parts[0], $parts[1], $parts[1].Length, $parts[1].EndsWith("n"), $parts[1].Contains("`r")
        }
    }

Write-Host "`n=== 5. MEDIA-MEDIC SUMMARY & STALLED ===" -ForegroundColor Cyan
$st = Invoke-RestMethod -Uri "http://127.0.0.1:3090/api/webhooks/status" -TimeoutSec 5
$st.Summary | ConvertTo-Json -Depth 4 -Compress
$stalled = @($st.recent_traces) | Where-Object { $_.status -eq "stalled" }
"Stalled traces: {0}" -f $stalled.Count

Write-Host "`n=== 6. TELEGRAM TEST ===" -ForegroundColor Cyan
$nt = Invoke-RestMethod -Method Post -Uri "http://127.0.0.1:3090/api/webhooks/notify/test" -TimeoutSec 10
"ok={0} status={1} http={2} msg_id={3}" -f $nt.ok, $nt.results.telegram.status, $nt.results.telegram.http_status, $nt.results.telegram.external_message_id

Write-Host "`n=== 7. SEERR preventSearch ===" -ForegroundColor Cyan
docker exec seerr sh -c "cat /app/config/settings.json" | Select-String -Pattern "preventSearch"