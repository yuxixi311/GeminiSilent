# Offline wrapper tests. Use a disposable copy of an actual seven-file bundle.
# This script never supplies ConfirmUpload or calls a Steam client.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Content,
    [Parameter(Mandatory)][string]$Scratch,
    [string]$Workshop = (Join-Path $PSScriptRoot '..\..\release\steam_workshop')
)
$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetFullPath($Scratch)) ('verify-' + [Guid]::NewGuid().ToString('N'))
$stage = Join-Path $root 'release\steam_workshop'
$run = Join-Path $root 'work\builds\offline'
$bundle = Join-Path $run 'workshop-check'
$dest = Join-Path $bundle 'content'
$receipt = Join-Path $run 'review.json'
$script = Join-Path $stage 'update_workshop.ps1'
[void][IO.Directory]::CreateDirectory($stage)
[void][IO.Directory]::CreateDirectory($dest)
Copy-Item -LiteralPath (Join-Path $Workshop 'update_workshop.ps1') -Destination $script
$meta = Get-Content -LiteralPath (Join-Path $Content 'GeminiSilent.json') -Encoding UTF8 -Raw | ConvertFrom-Json
$version = $meta.version
$review = @{
    version = $version
    build = 'offline'
    bundle = 'workshop-check'
    workshop_content = @{}
    workshop_metadata = @{}
}
foreach ($name in 'GeminiSilent.dll','GeminiSilent.json','GeminiSilent.pck','GeminiSilentIcons.pck',
    'GeminiSilentCards.pck','GeminiSilentText.pck','mod_image.png') {
    $path = Join-Path $dest $name
    Copy-Item -LiteralPath (Join-Path $Content $name) -Destination $path
    $review.workshop_content[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
}
foreach ($name in 'workshop_item.vdf','preview_cover.jpg',"changelog-$version.txt") {
    $path = Join-Path $bundle $name
    Copy-Item -LiteralPath (Join-Path $Workshop $name) -Destination $path
    $review.workshop_metadata[$name] = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
}

$child = '3737335127'
$pair = @{ item = '3856169758'; child = $child }
$script:passed = 0
function Test-Preflight([string]$Name, [string]$Requested, [string]$Expect, [switch]$Changed) {
    $review | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $receipt -Encoding UTF8
    $hash = (Get-FileHash -LiteralPath $receipt -Algorithm SHA256).Hash
    if ($Changed) { Add-Content -LiteralPath $receipt -Value ' ' -Encoding UTF8 }
    $options = @{Version=$version;RunId='offline';ReviewSha256=$hash}
    if ($Requested) { $options.RemoveDependency = $Requested }
    $failure = $null
    try { $log = (& $script @options 6>&1 | Out-String) }
    catch { $failure = $_.Exception.Message }
    if ($Expect) {
        if (!$failure -or $failure -notmatch $Expect) { throw "$Name unexpected outcome $failure" }
    } elseif ($failure -or $log -notmatch 'Offline preflight only' -or
        [bool]$Requested -ne ($log -match 'remove BaseLib')) { throw "$Name failed $failure $log" }
    Write-Output "PASS $Name"
    $script:passed++
}
Test-Preflight 'legacy' '' ''
Test-Preflight 'unreviewed option' $child 'must be supplied together'
$review.workshop_remove_dependency = $pair
Test-Preflight 'matching offline authorization' $child ''
Test-Preflight 'no option' '' 'must be supplied together'
Test-Preflight 'wrong option' '3856169758' 'RemoveDependency'
Test-Preflight 'changed fingerprint' $child 'receipt changed' -Changed
foreach ($bad in @(@{item='1';child=$child}, @{item=$pair.item;child='1'}, @{item=$pair.item;child=[long]$child},
    @{item=$pair.item;child=$child;extra='1'})) {
    $review.workshop_remove_dependency = $bad
    Test-Preflight 'wrong reviewed pair or type' $child 'Unapproved Workshop dependency pair'
}
$review.workshop_remove_dependency = $pair
$manifest = Join-Path $dest 'GeminiSilent.json'
$meta.dependencies = @('BaseLib')
$meta | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $manifest -Encoding UTF8
Test-Preflight 'changed content' $child 'Review mismatch'
$review.workshop_content['GeminiSilent.json'] = (Get-FileHash -LiteralPath $manifest -Algorithm SHA256).Hash
Test-Preflight 'nonempty dependencies' $child 'empty dependency list'
Write-Output "PREFLIGHT_OFFLINE_OK $script:passed"
