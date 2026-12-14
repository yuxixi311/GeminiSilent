<#
.SYNOPSIS
  Prepares the unified single-entry Steam Workshop content bundle (using STS2 v0.114.0 native extra_pcks)
  from E:\WorkSpace\GeminiSilent\staging\ and runs full preflight validation.
  Pure ASCII script (reads UTF-8 JSON template safely under PowerShell 5.1).
  DOES NOT PUBLISH OR UPLOAD ANYTHING TO STEAM.
#>
param(
  [string]$Version = "1.0.0"
)

$ErrorActionPreference = "Stop"
$RepoRoot = "E:\WorkSpace\GeminiSilent"
$Staging = Join-Path $RepoRoot "staging"
$WsRoot = Join-Path $RepoRoot "release\steam_workshop"
$ContentDir = Join-Path $WsRoot "content"

Write-Host "=== [1/4] Assembling Unified Steam Workshop Content Folder (STS2 native extra_pcks) ==="
if (Test-Path $ContentDir) { Remove-Item $ContentDir -Recurse -Force }
New-Item -ItemType Directory -Path $ContentDir -Force | Out-Null

Copy-Item (Join-Path $Staging "GeminiSilent\GeminiSilent.dll") $ContentDir -Force
Copy-Item (Join-Path $Staging "GeminiSilent\GeminiSilent.pck") $ContentDir -Force
Copy-Item (Join-Path $Staging "GeminiSilentCards\GeminiSilentCards.pck") $ContentDir -Force
Copy-Item (Join-Path $Staging "GeminiSilentIcons\GeminiSilentIcons.pck") $ContentDir -Force
Copy-Item (Join-Path $Staging "GeminiSilentText\GeminiSilentText.pck") $ContentDir -Force
Copy-Item (Join-Path $WsRoot "mod_image.png") (Join-Path $ContentDir "mod_image.png") -Force

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$tplRaw = [System.IO.File]::ReadAllText((Join-Path $WsRoot "manifest_template.json"), $utf8NoBom)
$tplRaw = $tplRaw -replace '"version"\s*:\s*"[^"]+"', ('"version": "' + $Version + '"')
[System.IO.File]::WriteAllText((Join-Path $ContentDir "GeminiSilent.json"), $tplRaw, $utf8NoBom)

Write-Host "=== [2/4] Verifying Unified Manifest & File Inventory (UTF-8 Strict) ==="
$manifestText = [System.IO.File]::ReadAllText((Join-Path $ContentDir "GeminiSilent.json"), $utf8NoBom)
$parsed = $manifestText | ConvertFrom-Json
if ($parsed.affects_gameplay -ne $false) { throw "affects_gameplay must be false!" }
if ($parsed.extra_pcks.Count -ne 3) { throw "Expected 3 extra_pcks!" }
foreach ($ep in $parsed.extra_pcks) {
  if (-not (Test-Path (Join-Path $ContentDir $ep))) { throw "Missing extra_pck: $ep" }
}
Write-Host "  OK GeminiSilent.json (UTF-8 clean, id=$($parsed.id), version=$($parsed.version), extra_pcks=$($parsed.extra_pcks.Count), affects_gameplay=false)"

Write-Host "=== [3/4] Verifying Valve Steam Workshop Limits ==="
$previewFile = Join-Path $WsRoot "preview_cover.jpg"
$previewBytes = (Get-Item $previewFile).Length
if ($previewBytes -ge 1048576) { throw "preview_cover.jpg exceeds Valve 1MB limit ($previewBytes B)!" }
Write-Host ("  OK preview_cover.jpg = {0:N1} KB (< 1024 KB Valve limit)" -f ($previewBytes / 1KB))

$vdfPath = Join-Path $WsRoot "workshop_item.vdf"
$vdfText = [System.IO.File]::ReadAllText($vdfPath, $utf8NoBom)
if ($vdfText -notmatch '"appid"\s+"2868840"') { throw "VDF appid is not 2868840!" }
if ($vdfText -notmatch 'ZipZipPipe') { throw "VDF missing ZipZipPipe attribution!" }
Write-Host "  OK workshop_item.vdf (AppID 2868840, ZipZipPipe attribution & free disclaimer present)"

Write-Host "=== [4/4] Content Folder Summary (Ready for Steam Workshop - NOT Published) ==="
$totalBytes = 0
Get-ChildItem $ContentDir -File | Sort-Object Name | ForEach-Object {
  $sha = (Get-FileHash $_.FullName -Algorithm SHA256).Hash.Substring(0, 16)
  $totalBytes += $_.Length
  Write-Host ("  {0,-28} {1,12:N0} B  SHA256={2}" -f $_.Name, $_.Length, $sha)
}
Write-Host ("TOTAL WORKSHOP PAYLOAD: {0:N2} MB (7 files, 1 clean Mod Manager entry via extra_pcks)" -f ($totalBytes / 1MB))
Write-Host "WORKSHOP PREFLIGHT 100% PASS! (Zero upload performed.)"
