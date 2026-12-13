param(
    [switch]$SkipDeploy,
    [switch]$RebuildBaseSpine,
    [string]$Sts2ModsDir = "D:\SteamLibrary\steamapps\common\Slay the Spire 2\mods"
)

$ErrorActionPreference = "Stop"
$repo = "E:\WorkSpace\GeminiSilent"
$dotnet = Join-Path $repo "work\tools\dotnet-9\dotnet.exe"
$godot = Join-Path $repo "work\tools\godot-4.5.1\Godot_v4.5.1-stable_mono_win64\Godot_v4.5.1-stable_mono_win64_console.exe"
$packGd = Join-Path $repo "tools\pack_pck.gd"
$stageRoot = Join-Path $repo "staging"

$env:DOTNET_ROOT = Join-Path $repo "work\tools\dotnet-9"
$env:DOTNET_ROLL_FORWARD = "Major"
$env:PATH = "$env:DOTNET_ROOT;$env:PATH"

Write-Host "=== [1/4] Build GeminiSilent.dll (.NET 9 Release) ==="
& $dotnet build (Join-Path $repo "src\GeminiSilent.Mod\GeminiSilent.Mod.csproj") -c Release
if ($LASTEXITCODE -ne 0) { throw "dotnet build failed" }

Write-Host "`n=== [2/4] Verify Sealed/Promoted Spine 4.2.43 Skeleton ==="
if ($RebuildBaseSpine) {
    Write-Host "  (-RebuildBaseSpine set — rebuilding 17-anim base via build_hakimi_spine.py)"
    uv run --python 3.12 --with pillow --with numpy (Join-Path $repo "tools\spine_builder\build_hakimi_spine.py")
    if ($LASTEXITCODE -ne 0) { throw "build_hakimi_spine.py failed" }
} else {
    $skelDir = Join-Path $repo "godot\GeminiSilent\gemini_silent\skeleton"
    foreach ($req in @("hakimi.png", "hakimi_normal.png", "hakimi_vfx.png", "hakimi.atlas", "hakimi.spine-json", "hakimi_skel_data.tres")) {
        $reqPath = Join-Path $skelDir $req
        if (-not (Test-Path $reqPath)) { throw "Missing required Spine skeleton asset: $reqPath" }
    }
    Write-Host "  Preserving promoted Spine 4.2.43 skeleton under $skelDir (pass -RebuildBaseSpine to regenerate 17-anim base)"
}

Write-Host "`n=== [3/4] Import & Export 4 Godot 4.5.1 PCK v3 Packages ==="
$packages = @("GeminiSilent", "GeminiSilentCards", "GeminiSilentIcons", "GeminiSilentText")
if (Test-Path $stageRoot) { Remove-Item -Recurse -Force $stageRoot }

foreach ($pkg in $packages) {
    $projDir = Join-Path $repo "godot\$pkg"
    $outDir = Join-Path $stageRoot $pkg
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null

    Write-Host "  -> Importing $pkg via Godot 4.5.1..."
    & $godot --headless --path $projDir --import --quit | Out-Null

    $outPck = Join-Path $outDir "$pkg.pck"
    Write-Host "  -> Packing $pkg.pck (PCK v3)..."
    & $godot --headless --path $projDir --script $packGd -- $outPck
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $outPck)) {
        throw "Failed to pack $pkg.pck"
    }

    # Copy manifest JSON beside .pck
    Copy-Item -Force (Join-Path $projDir "$pkg.json") (Join-Path $outDir "$pkg.json")

    if ($pkg -eq "GeminiSilent") {
        Copy-Item -Force (Join-Path $repo "src\GeminiSilent.Mod\bin\Release\net9.0\GeminiSilent.dll") (Join-Path $outDir "GeminiSilent.dll")
    }
}

Write-Host "`n=== [4/4] Verify PCK v3 Headers & Staged Output ==="
uv run --python 3.12 (Join-Path $repo "tools\verify_pck.py") $stageRoot
if ($LASTEXITCODE -ne 0) { throw "PCK v3 header verification failed" }

if (-not $SkipDeploy) {
    Write-Host "`n=== Deploying 4 packages to $Sts2ModsDir ==="
    foreach ($pkg in $packages) {
        $dst = Join-Path $Sts2ModsDir $pkg
        if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
        Copy-Item -Recurse -Force (Join-Path $stageRoot $pkg) $dst
        Write-Host "  Deployed -> $dst"
    }
} else {
    Write-Host "`n(SkipDeploy set — staged artifacts ready under $stageRoot)"
}
