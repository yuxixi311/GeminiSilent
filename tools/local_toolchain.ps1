# Find optional, ignored tool installations. Never resolve build outputs here.
function Get-GeminiToolchain([string]$Python = $env:GS_PYTHON) {
    $repo = Split-Path -Parent $PSScriptRoot
    $roots = @($repo)
    if (Test-Path -LiteralPath (Join-Path $repo '.git') -PathType Leaf) {
        $common = & git -C $repo rev-parse --path-format=absolute --git-common-dir
        if ($LASTEXITCODE -eq 0) { $roots += Split-Path -Parent $common }
    }
    $tools = $env:GS_TOOLS
    foreach ($root in $roots) {
        $candidate = Join-Path $root 'work\tools'
        if (-not $tools -and (Test-Path -LiteralPath (Join-Path $candidate 'dotnet-9\dotnet.exe') -PathType Leaf)) {
            $tools = $candidate
        }
        $candidate = Join-Path $root 'work\ComfyUI\.venv\Scripts\python.exe'
        if (-not $Python -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            $Python = $candidate
        }
    }
    if (-not $Python) { $Python = 'python' }
    if (-not $tools) { $tools = Join-Path $repo 'work\tools' }
    return @{ Python = $Python; Tools = $tools }
}
