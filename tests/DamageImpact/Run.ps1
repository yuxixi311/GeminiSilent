# Run in a separate pwsh process. Tests use a private copy under work/qa.
[CmdletBinding()]
param(
    [string]$Dotnet,
    [string]$Godot,
    [switch]$Gpu
)
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if (!$Dotnet -or !$Godot) {
    . (Join-Path $repo 'tools\local_toolchain.ps1')
    $tools = (Get-GeminiToolchain).Tools
    if (!$Dotnet) { $Dotnet = Join-Path $tools 'dotnet-9\dotnet.exe' }
    if (!$Godot) {
        $Godot = (Get-ChildItem (Join-Path $tools 'godot-4.5.1') -Recurse -Filter '*_console.exe' | Select-Object -First 1).FullName
    }
}
$Dotnet = (Resolve-Path -LiteralPath $Dotnet).Path
$Godot = (Resolve-Path -LiteralPath $Godot).Path
$work = Join-Path $repo ('work\qa\impact-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
$env:DOTNET_ROOT = Split-Path -Parent $Dotnet
$env:DOTNET_ROLL_FORWARD = 'Major'
$env:DOTNET_CLI_HOME = "$work\cli"
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
$env:DOTNET_NOLOGO = '1'
$env:DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE = 'true'
$env:NUGET_PACKAGES = "$work\packages"
$env:APPDATA = "$work\app"
$env:LOCALAPPDATA = "$work\local"
$env:TEMP = "$work\tmp"
$env:TMP = $env:TEMP
foreach ($path in @($env:TEMP, $env:APPDATA, $env:LOCALAPPDATA, $env:DOTNET_CLI_HOME)) {
    [void][IO.Directory]::CreateDirectory($path)
}
Write-Output "Offline test outputs $work"
foreach ($source in @(
    'src/GeminiSilent.Mod/GeminiSilentConfig.cs',
    'src/GeminiSilent.Mod/Patches/CreatureVisualsPatch.cs',
    'src/GeminiSilent.Mod/Patches/SkinCompatGuard.cs',
    'src/GeminiSilent.Mod/Patches/CutInPatch.cs',
    'tests/DamageImpact/Cases.cs',
    'tests/DamageImpact/Doubles.cs',
    'tests/DamageImpact/Impact.csproj'
)) {
    $target = Join-Path $work $source
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $target))
    Copy-Item -LiteralPath (Join-Path $repo $source) -Destination $target
}
[IO.File]::WriteAllText("$work\NuGet.Config", '<configuration><packageSources><clear/></packageSources></configuration>')
$cs = Join-Path $work 'tests\DamageImpact'
& $Dotnet build "$cs\Impact.csproj" --configuration Release --disable-build-servers -v:q
if ($LASTEXITCODE) { throw 'C# build failed' }
& $Dotnet "$cs\bin\Release\net9.0\Impact.dll" | Tee-Object -FilePath "$work\cs.log"
if ($LASTEXITCODE -or (Get-Content -Raw "$work\cs.log") -notmatch 'ISOLATED C# cases=\d+ failed=0') {
    throw 'C# impact checks failed'
}

$hostDir = Join-Path $work 'host'
$scripts = Join-Path $hostDir 'gemini_silent\scripts'
[void][IO.Directory]::CreateDirectory($scripts)
$assets = Join-Path $repo 'godot\GeminiSilent\gemini_silent'
# The director preloads the sonic ink shader even for the headless host.
$shaders = Join-Path $hostDir 'gemini_silent\shaders'
[void][IO.Directory]::CreateDirectory($shaders)
Copy-Item -LiteralPath "$assets\shaders\hakimi_sonic_ink.gdshader" -Destination $shaders
Copy-Item -LiteralPath "$assets\scripts\hakimi_director.gd" -Destination $scripts
Copy-Item -LiteralPath "$assets\shaders\hakimi_rim_light.gdshader" -Destination "$hostDir\rim.gdshader"
Copy-Item -LiteralPath "$PSScriptRoot\probe.gd" -Destination $hostDir
@'
config_version=5
[application]
config/name="DamageImpactProbe"
[debug]
file_logging/enable_file_logging=false
'@ | Set-Content -LiteralPath "$hostDir\project.godot" -Encoding utf8NoBOM
$common = @('--audio-driver', 'Dummy', '--fixed-fps', '60', '--quit-after', '200', '--script', 'res://probe.gd')
Push-Location -LiteralPath $hostDir
try {
    & $Godot --headless --log-file "$work\director.log" @common
    $log = Get-Content -Raw "$work\director.log"
    if ($LASTEXITCODE -or $log -match 'ERROR|WARNING|\bFAIL\b' -or $log -notmatch 'ISOLATED GODOT checks=\d+ failed=0') {
        throw 'Headless director checks failed'
    }
    if ($Gpu) {
        $gpuArgs = @('--log-file', ('"{0}\gpu.log"' -f $work), '--rendering-driver', 'vulkan',
            '--resolution', '64x64', '--position', '-22000,-22000') + $common + @('--', '--gpu')
        $proc = Start-Process -FilePath $Godot -WorkingDirectory $hostDir -ArgumentList $gpuArgs -WindowStyle Hidden -PassThru -Wait
        $log = Get-Content -Raw "$work\gpu.log"
        Write-Output $log
        if ($proc.ExitCode -or $log -match 'ERROR|WARNING|\bFAIL\b' -or $log -notmatch 'PIXELS restored on exit' -or
            $log -notmatch 'ISOLATED GODOT checks=\d+ failed=0') { throw 'GPU director checks failed' }
    }
} finally {
    Pop-Location
}
