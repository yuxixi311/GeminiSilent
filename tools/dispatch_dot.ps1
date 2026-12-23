# Gemini (Antigravity) -> Codex Dot (Astra Ultra Subagent Swarm) Dispatch Runner
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$OrderFile,
    [string]$Worktree = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string]$Profile = 'dot-astra',
    [ValidateSet('read-only', 'workspace-write', 'danger-full-access')][string]$Sandbox = 'workspace-write',
    [string]$CodexExe = 'C:\Program Files\WindowsApps\OpenAI.Codex_26.1212.5555.0_x64__2p2nqsd0c76g0\app\resources\codex.exe',
    [switch]$Ephemeral
)

$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $CodexExe)) {
    $found = Get-Command codex -ErrorAction SilentlyContinue
    if ($found) { $CodexExe = $found.Source } else { throw "Codex executable not found: $CodexExe" }
}
$OrderPath = (Resolve-Path -LiteralPath $OrderFile).Path
$OrderStem = [IO.Path]::GetFileNameWithoutExtension($OrderPath)
$DispatchRoot = Join-Path $Worktree 'work\dispatch'
$ReceiptDir = Join-Path $DispatchRoot 'receipts'
$LogDir = Join-Path $DispatchRoot 'logs'
New-Item -ItemType Directory -Force -Path $ReceiptDir, $LogDir | Out-Null

$ReceiptPath = Join-Path $ReceiptDir "$OrderStem-receipt.md"
$JsonlPath = Join-Path $LogDir "$OrderStem.jsonl"
$StderrPath = Join-Path $LogDir "$OrderStem.stderr.log"

$PromptText = [IO.File]::ReadAllText($OrderPath, [Text.UTF8Encoding]::new($false))
$DispatchBanner = @"
[GEMINI COORDINATOR DISPATCH :: $OrderStem]
Worktree: $Worktree
Expected Receipt File: $ReceiptPath

REMINDER TO DOT (MANDATORY):
- You are Dot (orchestrator/translator ONLY). Do NOT do the engineering work yourself.
- Spawn as many subagents as needed in parallel; EVERY subagent MUST use at least model `gpt-6.2-astra` with reasoning effort `ultra` (prefer `gpt-6.3-astra` with effort `ultra`).
- Keep file write scopes disjoint across parallel subagents.
- Never push to origin/main, never publish releases, never touch Steam mods/.
- Write or return a complete structured receipt listing every spawned subagent (role, model, reasoning effort), modified files, verification commands + results, and any blockers.

--- BEGIN WORK ORDER ---
$PromptText
--- END WORK ORDER ---
"@

$argList = @(
    'exec',
    '-p', $Profile,
    '--strict-config',
    '-C', $Worktree,
    '-s', $Sandbox,
    '--json',
    '-o', $ReceiptPath
)
if ($Ephemeral) { $argList += '--ephemeral' }
$argList += '-'

Write-Host "=== Dispatching $OrderStem to Codex Dot (profile=$Profile, sandbox=$Sandbox) ==="
Write-Host "  Worktree : $Worktree"
Write-Host "  Receipt  : $ReceiptPath"
Write-Host "  JSONL    : $JsonlPath"

# Pass UTF-8 prompt cleanly over stdin without PowerShell encoding corruption
$quotedArgs = @($argList | ForEach-Object {
    if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
}) -join ' '

$psi = [Diagnostics.ProcessStartInfo]::new()
$psi.FileName = $CodexExe
$psi.Arguments = $quotedArgs
$psi.WorkingDirectory = $Worktree
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
$psi.StandardErrorEncoding = [Text.UTF8Encoding]::new($false)

$proc = [Diagnostics.Process]::new()
$proc.StartInfo = $psi
[void]$proc.Start()

$utf8NoBom = [Text.UTF8Encoding]::new($false)
$stdinWriter = [IO.StreamWriter]::new($proc.StandardInput.BaseStream, $utf8NoBom)
$stdinWriter.Write($DispatchBanner)
$stdinWriter.Flush()
$stdinWriter.Close()

$outTask = $proc.StandardOutput.ReadToEndAsync()
$errTask = $proc.StandardError.ReadToEndAsync()
$proc.WaitForExit()

[IO.File]::WriteAllText($JsonlPath, $outTask.Result, $utf8NoBom)
[IO.File]::WriteAllText($StderrPath, $errTask.Result, $utf8NoBom)

$ec = $proc.ExitCode
Write-Host "DOT_EXIT=$ec"

# Summarize spawned subagents & models from JSONL telemetry
$py = 'E:\WorkSpace\GeminiSilent\work\ComfyUI\.venv\Scripts\python.exe'
if (Test-Path $py) {
    $env:DISPATCH_JSONL = $JsonlPath
    @'
import json, os
from pathlib import Path

p = Path(os.environ["DISPATCH_JSONL"])
events = []
for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
    line = line.strip()
    if not line.startswith("{"):
        continue
    try:
        events.append(json.loads(line))
    except Exception:
        pass

print(f"JSONL_EVENTS={len(events)}")
spawn_calls = []
errors = []
for ev in events:
    t = ev.get("type", "")
    if "error" in t.lower():
        errors.append(ev)
    item = ev.get("item") if isinstance(ev.get("item"), dict) else {}
    raw = json.dumps(ev, ensure_ascii=False)
    if "spawn_agent" in raw or item.get("type") in ("collab_tool_call", "collab_agent_tool_call"):
        spawn_calls.append(ev)

print(f"SUBAGENT_EVENTS={len(spawn_calls)} ERRORS={len(errors)}")
for idx, sc in enumerate(spawn_calls[:20], 1):
    s = json.dumps(sc, ensure_ascii=False)
    print(f"  [subagent {idx}] {s[:360]}")
for e in errors[:5]:
    print("  [error]", json.dumps(e, ensure_ascii=False)[:300])
'@ | & $py -
}

if (Test-Path $ReceiptPath) {
    Write-Host "=== Receipt preview ($ReceiptPath) ==="
    Get-Content -LiteralPath $ReceiptPath -Encoding UTF8 -TotalCount 40
}

exit $ec
