# Update the existing item from a reviewed payload only. Default is completely offline.
[CmdletBinding()]
param(
  [Parameter(Mandatory=$true)][ValidatePattern('\A[0-9]+\.[0-9]+\.[0-9]+\z')][string]$Version,
  [Parameter(Mandatory=$true)][ValidatePattern('\A[a-zA-Z0-9-]{1,64}\z')][string]$RunId,
  [Parameter(Mandatory=$true)][ValidatePattern('\A[a-fA-F0-9]{64}\z')][string]$ReviewSha256,
  [ValidatePattern('\A3737335127\z')][string]$RemoveDependency,
  [switch]$ConfirmUpload
)

$ErrorActionPreference = 'Stop'
$RepoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$PubProj = Join-Path $RepoRoot 'tools\SteamWorkshopPublisher\SteamWorkshopPublisher.csproj'
$Sts2Dir = 'D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64'
$Run = Join-Path $RepoRoot "work\builds\$RunId"
$Receipt = Join-Path $Run 'review.json'
if ((Get-FileHash -LiteralPath $Receipt -Algorithm SHA256).Hash -ne $ReviewSha256) {
    throw 'Review receipt changed.'
}
$Review = Get-Content -LiteralPath $Receipt -Encoding UTF8 -Raw | ConvertFrom-Json
if ($Review.version -cne $Version -or $Review.build -cne $RunId -or
    $Review.bundle -cnotmatch '\Aworkshop-[a-zA-Z0-9-]{1,64}\z') { throw 'Wrong version, build or bundle.' }
# Bind the exact mutation to both the hashed review and this invocation.
$RemoveBaseLib = $PSBoundParameters.ContainsKey('RemoveDependency')
$HasRemovalPlan = $null -ne $Review.PSObject.Properties['workshop_remove_dependency']
if ($HasRemovalPlan -ne $RemoveBaseLib) { throw 'The dependency plan and -RemoveDependency must be supplied together.' }
if ($RemoveBaseLib) {
    $plan = $Review.workshop_remove_dependency
    if ($plan -isnot [pscustomobject] -or @($plan.PSObject.Properties).Count -ne 2 -or
        $plan.item -isnot [string] -or $plan.item -cne '3856169758' -or
        $plan.child -isnot [string] -or $plan.child -cne '3737335127' -or
        $RemoveDependency -cne $plan.child) {
        throw 'Unapproved Workshop dependency pair.'
    }
}

$Bundle = Join-Path $Run $Review.bundle
$Content = Join-Path $Bundle 'content'
$Notes = "changelog-$Version.txt"
$Expected = @('GeminiSilent.dll','GeminiSilent.json','GeminiSilent.pck','GeminiSilentIcons.pck',
              'GeminiSilentCards.pck','GeminiSilentText.pck','mod_image.png')

# Previews live beside the VDF, never inside the mod. Old single-image
# receipts remain valid. An absent field retains content-only publishing.
$Showcases = @()
if ($Review.PSObject.Properties['workshop_showcase']) {
    $Showcases = @($Review.workshop_showcase)
    if ($Showcases.Count -lt 1 -or $Showcases.Count -gt 4) { throw 'Invalid showcase count.' }
    for ($i = 0; $i -lt $Showcases.Count; $i++) {
        $image = $Showcases[$i]
        $expectedName = '{0:D2}_update.gif' -f (7 + $i)
        if ($image.name -isnot [string] -or $image.sha256 -isnot [string] -or
            $image.sha256 -notmatch '\A[a-fA-F0-9]{64}\z' -or
            ($Showcases.Count -eq 1 -and $image.name -cnotmatch '\A07_update\.(gif|jpg|png)\z') -or
            ($Showcases.Count -gt 1 -and $image.name -cne $expectedName)) {
            throw 'Invalid showcase receipt.'
        }
    }
}

# Scope is part of the hashed receipt. Unspecified options keep the legacy behavior.
foreach ($flag in @('workshop_update_description', 'workshop_fixed_slots')) {
    if ($Review.PSObject.Properties[$flag] -and $Review.$flag -isnot [bool]) {
        throw "Invalid Workshop option: $flag"
    }
}
$UpdateDescription = $true -eq $Review.workshop_update_description
$FixedSlots = $true -eq $Review.workshop_fixed_slots
if ($FixedSlots -and !$Showcases.Count) { throw 'Fixed slots require a reviewed showcase.' }

function Assert-ReviewedPayload {
    if ((Get-FileHash -LiteralPath $Receipt -Algorithm SHA256).Hash -ne $ReviewSha256) {
        throw 'Review receipt changed during preflight.'
    }
    foreach ($folder in @($Run, $Bundle, $Content)) {
        $item = Get-Item -LiteralPath $folder -Force
        if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw 'Unexpected or redirected bundle directory.'
        }
    }
    foreach ($image in $Showcases) {
        $ShowcaseFile = Join-Path $Bundle $image.name
        $media = Get-Item -LiteralPath $ShowcaseFile -Force
        if ($media.PSIsContainer -or ($media.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            $media.Length -eq 0 -or $media.Length -ge 1000000 -or $media.Name -cne $image.name -or
            (Get-FileHash -LiteralPath $ShowcaseFile -Algorithm SHA256).Hash -ne $image.sha256) {
            throw 'Showcase size, path or digest mismatch.'
        }
    }
    $actual = @(Get-ChildItem -LiteralPath $Content -Force)
    if ($actual.Count -ne 7 -or (Compare-Object $Expected $actual.Name -CaseSensitive)) {
        throw 'The bundle must contain exactly the seven approved files.'
    }
    foreach ($name in ($Expected + @('workshop_item.vdf','preview_cover.jpg',$Notes))) {
        if ($Expected -ccontains $name) {
            $file = Join-Path $Content $name
            $sha = $Review.workshop_content.$name
        } else {
            $file = Join-Path $Bundle $name
            $sha = $Review.workshop_metadata.$name
        }
        $item = Get-Item -LiteralPath $file -Force
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            $item.Length -eq 0 -or (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne $sha) {
            throw "Review mismatch for $name"
        }
    }
    $meta = Get-Content -LiteralPath (Join-Path $Content 'GeminiSilent.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($meta.id -cne 'GeminiSilent' -or $meta.version -cne $Version -or $meta.affects_gameplay -isnot [bool] -or $meta.affects_gameplay) {
        throw 'Unexpected manifest.'
    }
    if ($RemoveBaseLib -and ($meta.dependencies -isnot [array] -or $meta.dependencies.Count -ne 0)) {
        throw 'The reviewed mod must explicitly declare an empty dependency list.'
    }
    $vdf = Get-Content -LiteralPath (Join-Path $Bundle 'workshop_item.vdf') -Raw -Encoding UTF8
    foreach ($pair in @{appid='2868840'; publishedfileid='3856169758'; contentfolder='content'; previewfile='preview_cover.jpg'}.GetEnumerator()) {
        $fields = [regex]::Matches($vdf,'(?im)^[ \t]*"'+$pair.Key+'"[ \t]+"([^"]*)"[ \t]*\r?$')
        if ($fields.Count -ne 1 -or $fields[0].Groups[1].Value -cne $pair.Value) { throw 'Unexpected Workshop target.' }
    }
}
Assert-ReviewedPayload
$ChangeNote = Get-Content -LiteralPath (Join-Path $Bundle $Notes) -Encoding UTF8 -Raw
if ([string]::IsNullOrWhiteSpace($ChangeNote) -or !$ChangeNote.Contains("v$Version")) { throw 'Wrong notes.' }
# Keep both language sections useful on their own, including the feedback link.
if ([version]$Version -ge [version]'1.0.4') {
    $sections = [regex]::Split($ChangeNote.Trim(), '(?m)(?<=\n)(?=GeminiSilent v)')
    $issues = 'https://github.com/yuxixi311/GeminiSilent/issues'
    if ($sections.Count -ne 2) { throw 'Expected Chinese and English changelog sections.' }
    $headings = @('下一版预告与反馈', 'Up next and feedback')
    $channels = @('Steam 创意工坊', 'Steam Workshop')
    foreach ($i in 0,1) {
        $paragraphs = [regex]::Split($sections[$i].Trim(), '\r?\n[ \t]*\r?\n')
        $lines = $paragraphs[-1] -split '\r?\n'
        if ($paragraphs.Count -lt 2 -or $lines.Count -lt 3 -or $lines[0] -cne $headings[$i] -or
            $lines[-1] -cne $issues -or !$paragraphs[-1].Contains($channels[$i]) -or
            !$paragraphs[-1].Contains('GitHub Issues')) {
            throw "Check the next-update preview and both feedback channels under '$($headings[$i])'."
        }
    }
}
Write-Host "Reviewed Workshop payload verified (7 files, version $Version)."
if ($Showcases.Count) { Write-Host "Reviewed gallery previews verified ($($Showcases.Count))." }
if ($UpdateDescription) { Write-Host 'Update the reviewed bilingual description and changelog. Preserve title, tags, cover and visibility.' }
if ($FixedSlots) { Write-Host 'Replace existing gallery slots in order. No appends or reordering.' }
if ($RemoveBaseLib) {
    Write-Host 'Reviewed request: remove BaseLib (3737335127) from item 3856169758 after verified submission. Remote children not checked offline.'
}
if (!$ConfirmUpload) {
    Write-Host 'Offline preflight only. No upload.'
    return
}

. (Join-Path $RepoRoot 'tools\local_toolchain.ps1')
$env:DOTNET_ROOT = Join-Path (Get-GeminiToolchain).Tools 'dotnet-9'
$env:DOTNET_ROLL_FORWARD = "Major"
$env:PATH = "$env:DOTNET_ROOT;$env:PATH"
Write-Host "=== [2/3] Checking current live Workshop manifest before update ==="
$before = $null
try {
  $before = (Invoke-RestMethod -Method Post -TimeoutSec 10 -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" -Body @{ itemcount = 1; "publishedfileids[0]" = "3856169758" }).response.publishedfiledetails[0]
  Write-Host "  Live Item 3856169758: hcontent_file=$($before.hcontent_file) time_updated=$($before.time_updated) subs=$($before.subscriptions)"
} catch {
  Write-Warning "Steam Web API pre-check skipped (transient network)."
}

Write-Host "=== [3/3] Compiling official ISteamUGC incremental updater ==="
dotnet build $PubProj -c Release -v q -p:NuGetAudit=false
if ($LASTEXITCODE -ne 0) { throw "Failed to build SteamWorkshopPublisher!" }
$binDir = Join-Path $RepoRoot "tools\SteamWorkshopPublisher\bin\Release\net9.0"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText((Join-Path $binDir "steam_appid.txt"), "2868840", $utf8NoBom)
Copy-Item (Join-Path $Sts2Dir "steam_api64.dll") $binDir -Force
Copy-Item (Join-Path $Sts2Dir "Steamworks.NET.dll") $binDir -Force

# Keep the reviewed media read-locked from the final hash through submission.
$leases = @()
try {
    if ($RemoveBaseLib) {
        $leases += [IO.File]::Open($Receipt, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    }
    foreach ($name in @('workshop_item.vdf', $Notes)) {
        $leases += [IO.File]::Open((Join-Path $Bundle $name), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    }
    foreach ($image in $Showcases) {
        $leases += [IO.File]::Open((Join-Path $Bundle $image.name), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    }
    Assert-ReviewedPayload
    $pubArgs = @("--confirm-upload", "--vdf", (Join-Path $Bundle "workshop_item.vdf"))
    if ($RemoveBaseLib) {
        $pubArgs += @("--remove-dependency", $RemoveDependency, "--review-receipt", $Receipt, "--review-sha256", $ReviewSha256)
    }
    if ($UpdateDescription) {
        $pubArgs += @("--reviewed-text", (Join-Path $Bundle $Notes))
    } else {
        $pubArgs += @("--changenote", $ChangeNote)
    }
    if ($Showcases.Count) {
        $pubArgs += @("--update-showcase", (Join-Path $Bundle $Showcases[0].name))
        if ($Showcases.Count -gt 1) { $pubArgs += @("--showcase-count", [string]$Showcases.Count) }
        if ($FixedSlots) { $pubArgs += "--fixed-showcase-slots" }
    }
    Push-Location -LiteralPath $binDir
    try {
        & (Join-Path $binDir "SteamWorkshopPublisher.exe") @pubArgs
        $ec = $LASTEXITCODE
    } finally { Pop-Location }
} finally {
    foreach ($lease in $leases) { $lease.Dispose() }
}
if ($ec -eq 9) { throw 'Dependency preflight failed before content submission.' }
if ($ec -eq 10) { throw 'Partial success. Content submitted but dependency removal unverified. Inspect the item before retrying.' }
if ($ec -ne 0) { throw "SteamWorkshopPublisher failed with exit code $ec" }

if ($Showcases.Count) {
    Write-Host 'Gallery verification pending. Check both languages and the first six images before marking the previews live.'
}
Start-Sleep -Seconds 3
try {
  $after = (Invoke-RestMethod -Method Post -TimeoutSec 10 -Uri "https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/" -Body @{ itemcount = 1; "publishedfileids[0]" = "3856169758" }).response.publishedfiledetails[0]
  $beforeContent = if ($before) { $before.hcontent_file } else { "(unknown)" }
  $beforeTime    = if ($before) { $before.time_updated } else { "(unknown)" }
  if (-not $before -or $before.result -ne 1 -or $after.result -ne 1 -or
      $after.publishedfileid -ne '3856169758' -or -not $after.hcontent_file -or
      $beforeContent -eq $after.hcontent_file) {
    Write-Warning 'Submission returned. Live manifest change is not verified.'
    return
  }
  Write-Host "Live manifest change verified."
  Write-Host "  hcontent_file : $beforeContent -> $($after.hcontent_file)"
  Write-Host "  time_updated  : $beforeTime -> $($after.time_updated)"
  Write-Host "  file_size     : $($after.file_size) B"
  Write-Host "  Workshop URL  : https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758"
} catch {
  Write-Warning "Steam Web API post-check skipped (transient network)."
  Write-Host "  Workshop URL  : https://steamcommunity.com/sharedfiles/filedetails/?id=3856169758"
}
