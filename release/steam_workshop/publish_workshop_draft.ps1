<#
.SYNOPSIS
  Safe Steam Workshop uploader wrapper for Slay the Spire 2 (AppID 2868840, v1.0.0).
  Defaults to DRY-RUN mode. Will NEVER upload to Steam unless BOTH:
    1) `-ConfirmUpload` is explicitly passed by the user, AND
    2) `steamcmd.exe` is installed locally (fallback to official ISteamUGC uploader).
  Visibility follows `workshop_item.vdf` ("visibility" "0" = Public Release; change to "2" for Private Draft).
#>
param(
  [string]$SteamUser = "yuxixi31",
  [string]$SteamCmdPath = "E:\WorkSpace\GeminiSilent\work\tools\steamcmd\steamcmd.exe",
  [string]$Version = "1.0.0",
  [switch]$ConfirmUpload
)

$ErrorActionPreference = "Stop"
$WsRoot = "E:\WorkSpace\GeminiSilent\release\steam_workshop"
$VdfPath = Join-Path $WsRoot "workshop_item.vdf"

# Always run preflight check first
& (Join-Path $WsRoot "prepare_workshop_bundle.ps1") -Version $Version

if (-not (Test-Path $SteamCmdPath)) {
  $found = Get-Command steamcmd -ErrorAction SilentlyContinue
  if ($found) { $SteamCmdPath = $found.Source }
}

Write-Host ""
Write-Host "=== STEAM WORKSHOP UPLOAD PREFLIGHT ==="
Write-Host "  Steam Account : $SteamUser"
Write-Host "  Target AppID  : 2868840 (Slay the Spire 2)"
Write-Host "  Release Ver   : $Version"
Write-Host "  VDF Manifest  : $VdfPath"
Write-Host "  SteamCMD Path : $SteamCmdPath (Exists=$(Test-Path $SteamCmdPath))"

if (-not $ConfirmUpload) {
  Write-Host ""
  Write-Host "[DRY-RUN ONLY] No upload executed. To publish via SteamCMD when ready:"
  Write-Host "  1. Ensure SteamCMD is installed at $SteamCmdPath (download: https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip)"
  Write-Host "  2. Run: powershell -ExecutionPolicy Bypass -File `"$WsRoot\publish_workshop_draft.ps1`" -Version `"$Version`" -ConfirmUpload"
  Write-Host "  3. Complete Steam Guard login in console; SteamCMD will upload using visibility configured in workshop_item.vdf and write publishedfileid back into workshop_item.vdf."
  exit 0
}

if (-not (Test-Path $SteamCmdPath)) {
  throw "steamcmd.exe not found at '$SteamCmdPath'. Download official Valve SteamCMD zip (https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip) and extract to E:\WorkSpace\GeminiSilent\work\tools\steamcmd\ first."
}

Write-Host "[UPLOADING TO STEAM WORKSHOP (AppID 2868840)...]"
& $SteamCmdPath +login $SteamUser +workshop_build_item "$VdfPath" +quit
if ($LASTEXITCODE -ne 0) { throw "steamcmd exited with code $LASTEXITCODE" }
Write-Host "Upload finished! Verify your Steam Workshop page (visibility matches workshop_item.vdf)."
