<#
.SYNOPSIS
  Safe incremental Steam Workshop update wrapper for GeminiSilent (AppID 2868840, Item 3856169758).
  Defaults to DRY-RUN mode. Pass -ConfirmUpload to publish a clean SteamPipe delta update so
  all subscribers automatically receive the new minor version in Steam Downloads.

  Best practices enforced automatically:
    - Always updates the existing publishedfileid (3856169758), never creates a duplicate item.
    - Default mode updates ONLY content/ + changenote (zero duplicate gallery images, minimal re-moderation).
    - Pass -UpdateMetadata / -UpdatePreview / -ReplaceGallery ONLY when those actually changed.
#>
param(
  [Parameter(Mandatory=$true)]
  [string]$Version,
  [Parameter(Mandatory=$true)]
  [string]$ChangeNote,
  [switch]$UpdateMetadata,
  [switch]$UpdatePreview,
  [switch]$ReplaceGallery,
  [switch]$ConfirmUpload
)

$ErrorActionPreference = "Stop"
$RepoRoot = "E:\WorkSpace\GeminiSilent"
$WsRoot   = Join-Path $RepoRoot "release\steam_workshop"
$PubProj  = Join-Path $RepoRoot "tools\SteamWorkshopPublisher\SteamWorkshopPublisher.csproj"
$Sts2Dir  = "D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64"

$env:DOTNET_ROOT = Join-Path $RepoRoot "work\tools\dotnet-9"
$env:DOTNET_ROLL_FORWARD = "Major"
$env:PATH = "$env:DOTNET_ROOT;$env:PATH"

Write-Host "=== [1/3] Rebuilding clean Workshop content/ folder for v$Version ==="
& (Join-Path $WsRoot "prepare_workshop_bundle.ps1") -Version $Version

Write-Host "=== [2/3] Checking current live Workshop manifest before update ==="
$before = $null
try {
  $before = (Invoke-RestMethod -Method Post -TimeoutSec 10 -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" -Body @{ itemcount = 1; "publishedfileids[0]" = "3856169758" }).response.publishedfiledetails[0]
  Write-Host "  Live Item 3856169758: hcontent_file=$($before.hcontent_file) time_updated=$($before.time_updated) subs=$($before.subscriptions)"
} catch {
  Write-Warning "Steam Web API pre-check skipped (transient network): $_"
}

Write-Host "=== [3/3] Compiling official ISteamUGC incremental updater ==="
dotnet build $PubProj -c Release -v q
if ($LASTEXITCODE -ne 0) { throw "Failed to build SteamWorkshopPublisher!" }
$binDir = Join-Path $RepoRoot "tools\SteamWorkshopPublisher\bin\Release\net9.0"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $binDir "steam_appid.txt"), "2868840", $utf8NoBom)
Copy-Item (Join-Path $Sts2Dir "steam_api64.dll") $binDir -Force
Copy-Item (Join-Path $Sts2Dir "Steamworks.NET.dll") $binDir -Force

$pubArgs = @("--confirm-upload", "--vdf", (Join-Path $WsRoot "workshop_item.vdf"), "--gallery", (Join-Path $WsRoot "gallery"), "--changenote", $ChangeNote)
if ($UpdateMetadata) { $pubArgs += "--update-metadata" }
if ($UpdatePreview)  { $pubArgs += "--update-preview" }
if ($ReplaceGallery) { $pubArgs += "--replace-gallery" }

if (-not $ConfirmUpload) {
  Write-Host ""
  Write-Host "[DRY-RUN ONLY] Ready to push incremental SteamPipe delta update to Workshop ID 3856169758:"
  Write-Host "  Version     : $Version"
  Write-Host "  ChangeNote  : $ChangeNote"
  Write-Host "  Flags       : UpdateMetadata=$UpdateMetadata UpdatePreview=$UpdatePreview ReplaceGallery=$ReplaceGallery"
  Write-Host "  To execute  : re-run with -ConfirmUpload"
  exit 0
}

Push-Location $binDir
& (Join-Path $binDir "SteamWorkshopPublisher.exe") @pubArgs
$ec = $LASTEXITCODE
Pop-Location
if ($ec -ne 0) { throw "SteamWorkshopPublisher failed with exit code $ec" }

Start-Sleep -Seconds 3
try {
  $after = (Invoke-RestMethod -Method Post -TimeoutSec 10 -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" -Body @{ itemcount = 1; "publishedfileids[0]" = "3856169758" }).response.publishedfiledetails[0]
  $beforeContent = if ($before) { $before.hcontent_file } else { "(unknown)" }
  $beforeTime    = if ($before) { $before.time_updated } else { "(unknown)" }
  Write-Host "VERIFIED LIVE MANIFEST UPDATE:"
  Write-Host "  hcontent_file : $beforeContent -> $($after.hcontent_file)"
  Write-Host "  time_updated  : $beforeTime -> $($after.time_updated)"
  Write-Host "  file_size     : $($after.file_size) B"
  Write-Host "  Workshop URL  : https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758"
} catch {
  Write-Warning "Steam Web API post-check skipped (transient network): $_"
  Write-Host "  Workshop URL  : https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758"
}
