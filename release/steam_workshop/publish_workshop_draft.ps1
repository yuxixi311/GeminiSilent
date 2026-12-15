# Alternate SteamCMD entry point. Use the same frozen receipt as the primary uploader.
[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][string]$Version,
  [Parameter(Mandatory=$true)][string]$RunId,
  [Parameter(Mandatory=$true)][string]$ReviewSha256,
  [string]$SteamUser,
  [string]$SteamCmdPath,
  [switch]$ConfirmUpload
)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'update_workshop.ps1') -Version $Version -RunId $RunId -ReviewSha256 $ReviewSha256
if (!$ConfirmUpload) { return }
if (!$SteamUser -or !$SteamCmdPath -or !(Test-Path -LiteralPath $SteamCmdPath -PathType Leaf)) {
    throw 'SteamCMD requires a local executable and an explicitly supplied account. Prefer the Steamworks updater.'
}
$run = Join-Path $PSScriptRoot "..\..\work\builds\$RunId"
$receipt = Get-Content -LiteralPath (Join-Path $run 'review.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$dir = Join-Path $run $receipt.bundle
$cli = (Resolve-Path -LiteralPath $SteamCmdPath).Path
Push-Location -LiteralPath $dir
try {
    & $cli +login $SteamUser +workshop_build_item (Join-Path $dir 'workshop_item.vdf') +quit
    if ($LASTEXITCODE -ne 0) { throw 'SteamCMD update failed.' }
} finally {
    Pop-Location
}
