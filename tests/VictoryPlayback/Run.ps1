# Execute in a fresh process. Only the ignored work/qa directory receives build outputs.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$GameDir = $env:Sts2ManagedDir,
    [string]$BaseLibDir = $env:BaseLibDir,
    [switch]$ExpectLegacyMiss
)
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
. (Join-Path $repo 'tools\local_toolchain.ps1')
$tools = (Get-GeminiToolchain).Tools
$env:DOTNET_ROOT = Join-Path $tools 'dotnet-9'
$env:DOTNET_ROLL_FORWARD = 'Major'
$env:PATH = $env:DOTNET_ROOT + ';' + $env:PATH
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$dot = Join-Path $env:DOTNET_ROOT 'dotnet.exe'
$godot = (Get-ChildItem (Join-Path $tools 'godot-4.5.1') -Recurse -Filter '*_console.exe' | Select-Object -First 1).FullName
if (!$godot) { throw 'Godot 4.5.1 Mono console executable missing.' }
$packages = Join-Path (Split-Path -Parent $godot) 'GodotSharp\Tools\nupkgs'
$Package = (Resolve-Path -LiteralPath $Package).Path
$mod = Join-Path $Package 'GeminiSilent.dll'
$env:PROBE_ICONS = Join-Path $Package 'GeminiSilentIcons.pck'
if (!(Test-Path -LiteralPath $mod)) {
    $mod = Join-Path $Package 'GeminiSilent\GeminiSilent.dll'
    $env:PROBE_ICONS = Join-Path $Package 'GeminiSilentIcons\GeminiSilentIcons.pck'
}
[xml]$config = Get-Content -LiteralPath (Join-Path $repo 'src\GeminiSilent.Mod\GeminiSilent.Mod.csproj') -Raw
if (!$GameDir) {
    $GameDir = Join-Path $config.Project.PropertyGroup.Sts2GameDir.InnerText 'data_sts2_windows_x86_64'
}
if (!$BaseLibDir) { $BaseLibDir = $config.Project.PropertyGroup.BaseLibDir.InnerText }
$GameDir = (Resolve-Path -LiteralPath $GameDir).Path
$BaseLibDir = (Resolve-Path -LiteralPath $BaseLibDir).Path
foreach ($path in @($packages,$mod,$env:PROBE_ICONS,"$GameDir\sts2.dll","$GameDir\0Harmony.dll","$BaseLibDir\BaseLib.dll")) {
    if (!(Test-Path -LiteralPath $path)) { throw "Missing test input $path" }
}
$work = Join-Path $repo ('work\qa\victory-' + [Guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($work)
$env:DOTNET_CLI_HOME = Join-Path $work 'cli'
foreach ($file in @('Probe.cs','Probe.csproj','project.godot','main.tscn')) {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot $file) -Destination $work
}
$feed = [Security.SecurityElement]::Escape($packages)
$nuget = '<configuration><packageSources><clear/><add key="godot" value="' + $feed + '"/></packageSources></configuration>'
[IO.File]::WriteAllText((Join-Path $work 'NuGet.Config'),$nuget)
Write-Host "Offline test outputs $work"
Push-Location -LiteralPath $work
try {
    & $dot build 'Probe.csproj' -c Debug -v quiet -p:NuGetAudit=false "-p:GameDir=$GameDir" "-p:BaseLibDir=$BaseLibDir" "-p:ModDll=$mod"
    if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }
    $copy = Join-Path $work '.godot\mono\temp\bin\Debug\GeminiSilent.dll'
    if ((Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $mod).Hash) { throw 'Wrong mod DLL.' }
    $env:PROBE_EXPECT = if ($ExpectLegacyMiss) { '0' } else { '1' }
    & $godot --path $work --headless --audio-driver Dummy --max-fps 120 --quit-after 3000 *> 'probe.log'
    $code = $LASTEXITCODE
    Get-Content -LiteralPath 'probe.log'
    if ($code -ne 0 -or !(Select-String -Path 'probe.log' -Pattern '^PROBE_DONE' -Quiet) -or
        (Select-String -Path 'probe.log' -Pattern '^(PROBE_FAIL|ERROR:|SCRIPT ERROR:)' -Quiet)) {
        throw 'Victory playback check failed.'
    }
} finally {
    Pop-Location
}
