# Run in a fresh PowerShell process. The host mounts the local base PCK read-only
# and exercises the packaged mod under Godot. It does not launch the game.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$GameDir = $env:Sts2ManagedDir,
    [string]$BaseLibDir = $env:BaseLibDir,
    [string]$OutRoot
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
$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
$dot = Join-Path $env:DOTNET_ROOT 'dotnet.exe'
$godot = (Get-ChildItem (Join-Path $tools 'godot-4.5.1') -Recurse -Filter '*_console.exe' | Select-Object -First 1).FullName
if (!$godot) { throw 'Godot 4.5.1 Mono console executable missing.' }
$packages = Join-Path (Split-Path -Parent $godot) 'GodotSharp\Tools\nupkgs'
$Package = (Resolve-Path -LiteralPath $Package).Path
$mod = Join-Path $Package 'GeminiSilent.dll'
if (!(Test-Path -LiteralPath $mod)) { $mod = Join-Path $Package 'GeminiSilent\GeminiSilent.dll' }
[xml]$config = Get-Content -LiteralPath (Join-Path $repo 'src\GeminiSilent.Mod\GeminiSilent.Mod.csproj') -Raw
if (!$GameDir) {
    $GameDir = Join-Path $config.Project.PropertyGroup.Sts2GameDir.InnerText 'data_sts2_windows_x86_64'
}
if (!$BaseLibDir) { $BaseLibDir = $config.Project.PropertyGroup.BaseLibDir.InnerText }
$GameDir = (Resolve-Path -LiteralPath $GameDir).Path
$BaseLibDir = (Resolve-Path -LiteralPath $BaseLibDir).Path
$env:TRAIL_PCK = Join-Path (Split-Path -Parent $GameDir) 'SlayTheSpire2.pck'
foreach ($path in @($packages,$mod,$env:TRAIL_PCK,"$GameDir\sts2.dll","$GameDir\0Harmony.dll","$BaseLibDir\BaseLib.dll")) {
    if (!(Test-Path -LiteralPath $path)) { throw "Missing test input $path" }
}
if (!$OutRoot) { $OutRoot = Join-Path $repo 'work\qa' }
$work = [IO.Path]::GetFullPath((Join-Path $OutRoot ('trail-' + [Guid]::NewGuid().ToString('N').Substring(0,8))))
$env:DOTNET_CLI_HOME = Join-Path $work 'cli'
$env:NUGET_PACKAGES = Join-Path $work 'nuget'
$env:APPDATA = Join-Path $work 'roaming'
$env:LOCALAPPDATA = Join-Path $work 'local'
$env:TEMP = Join-Path $work 'tmp'
$env:TMP = $env:TEMP
foreach ($path in $env:DOTNET_CLI_HOME,$env:APPDATA,$env:LOCALAPPDATA,$env:TEMP) {
    [void][IO.Directory]::CreateDirectory($path)
}
# Reuse the existing empty Godot host. The only test script is the local Probe.cs.
foreach ($file in 'Probe.csproj','project.godot','main.tscn') {
    Copy-Item -LiteralPath (Join-Path $repo "tests\VictoryPlayback\$file") -Destination $work
}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Probe.cs') -Destination $work
$feed = [Security.SecurityElement]::Escape($packages)
$nuget = '<configuration><packageSources><clear/><add key="godot" value="' + $feed + '"/></packageSources></configuration>'
[IO.File]::WriteAllText((Join-Path $work 'NuGet.Config'),$nuget)
Write-Host "Offline test outputs $work"
Push-Location -LiteralPath $work
try {
    & $dot build 'Probe.csproj' -c Debug -v quiet -warnaserror --disable-build-servers -p:NuGetAudit=false "-p:GameDir=$GameDir" "-p:BaseLibDir=$BaseLibDir" "-p:ModDll=$mod"
    if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }
    $copy = Join-Path $work '.godot\mono\temp\bin\Debug\GeminiSilent.dll'
    $hash = (Get-FileHash -LiteralPath $mod).Hash
    if ((Get-FileHash -LiteralPath $copy).Hash -ne $hash) { throw 'Wrong mod DLL.' }
    Write-Host "GeminiSilent.dll SHA256 $hash"
    # The Godot editor build resolves script paths before binding compiled classes
    # in sts2.dll. Create empty paths only in this fresh test host after compiling.
    foreach ($name in 'Vfx\NCardTrailVfx','Vfx\NCardTrail','Vfx\NCardFlyShuffleVfx','Cards\NCard','Rooms\NCombatRoom','Combat\NCreature','Cards\Holders\NHandCardHolder','Cards\Holders\NCardHolder','Combat\NPlayerHand') {
        $cs = Join-Path $work "src\Core\Nodes\$name.cs"
        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $cs))
        [IO.File]::WriteAllText($cs,'')
    }
    & $godot --path $work --headless --audio-driver Dummy --max-fps 120 --quit-after 900 --log-file "$work\engine.log" *> 'probe.log'
    $code = $LASTEXITCODE
    Get-Content -LiteralPath 'probe.log'
    if ($code -ne 0 -or !(Select-String -Path 'probe.log' -Pattern '^TRAIL_DONE' -Quiet) -or
        (Select-String -Path 'probe.log' -Pattern '^(TRAIL_FAIL|ERROR:|SCRIPT ERROR:|WARNING:)' -Quiet)) {
        throw 'Card trail test failed.'
    }
} finally {
    Pop-Location
}
