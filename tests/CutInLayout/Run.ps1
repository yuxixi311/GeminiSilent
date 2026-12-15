# Run with pwsh in a fresh process. Only the selected icons PCK supplies assets.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Package,
    [string]$Godot,
    [string]$Source,
    [switch]$Gpu,
    [switch]$PreviousLayout
)
$ErrorActionPreference = 'Stop'
$repo = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
if (!$Godot) {
    . (Join-Path $repo 'tools\local_toolchain.ps1')
    $tools = (Get-GeminiToolchain).Tools
    $Godot = (Get-ChildItem "$tools\godot-4.5.1" -Recurse -Filter '*_console.exe' | Select-Object -First 1).FullName
}
$Godot = (Resolve-Path -LiteralPath $Godot).Path
if (Test-Path -LiteralPath $Package -PathType Container) {
    if (Test-Path -LiteralPath "$Package\GeminiSilentIcons.pck") {
        $Package = Join-Path $Package 'GeminiSilentIcons.pck'
    } else {
        $Package = Join-Path $Package 'GeminiSilentIcons\GeminiSilentIcons.pck'
    }
}
$env:CUTIN_ICONS = (Resolve-Path -LiteralPath $Package).Path
$hash = (Get-FileHash -LiteralPath $env:CUTIN_ICONS).Hash
if ($Source) { $expected = (Get-FileHash -LiteralPath $Source).Hash }
$run = Join-Path $repo ('work\qa\cutin-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
$hostDir = Join-Path $run 'host'
$env:APPDATA = "$run\app"
$env:LOCALAPPDATA = "$run\local"
$env:TEMP = "$run\tmp"
$env:TMP = $env:TEMP
$env:DOTNET_CLI_HOME = "$run\cli"
$env:DOTNET_ROLL_FORWARD = 'Major'
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
foreach ($dir in @($hostDir, $env:TEMP, $env:APPDATA, $env:LOCALAPPDATA, $env:DOTNET_CLI_HOME)) {
    [void][IO.Directory]::CreateDirectory($dir)
}
Write-Output "CUTIN_PACKAGE_SHA256 $hash"
Write-Output "Offline test outputs $run"
Copy-Item -LiteralPath "$PSScriptRoot\probe.gd" -Destination $hostDir
[IO.File]::WriteAllText("$hostDir\project.godot", 'config_version=5')
$logFile = Join-Path $run 'probe.log'
$common = @('--audio-driver','Dummy','--fixed-fps','60','--quit-after','2000','--script','res://probe.gd')
if ($Gpu) {
    $gpuArgs = @('--log-file', ('"{0}"' -f $logFile), '--rendering-driver', 'vulkan',
        '--resolution','64x64','--position','-22000,-22000') + $common + @('--','--gpu')
    if ($PreviousLayout) { $gpuArgs += '--previous-layout' }
    $proc = Start-Process -FilePath $Godot -WorkingDirectory $hostDir -ArgumentList $gpuArgs -WindowStyle Hidden -PassThru -Wait
    $code = $proc.ExitCode
} else {
    if ($PreviousLayout) { $common += @('--', '--previous-layout') }
    & $Godot --headless --path $hostDir --log-file $logFile @common | Out-Null
    $code = $LASTEXITCODE
}
$log = Get-Content -Raw -LiteralPath $logFile
Write-Output $log
if ($code -or $log -match 'ERROR|WARNING|\bFAIL\b' -or $log -notmatch 'CUTIN_LAYOUT cases=252 frames=41076 rasters=\d+ failed=0') {
    throw 'Cut-in layout regression'
}
if ($Source -and $log -notmatch "SOURCE_SHA256 $expected") { throw 'Packaged script differs from source' }
if ((Get-FileHash -LiteralPath $env:CUTIN_ICONS).Hash -ne $hash) { throw 'PCK changed during probe' }
