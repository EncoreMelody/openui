# Start the OpenUI docs site (playground at /debug) and the self-hosted example app.
# All telemetry is turned off for these processes. The LLM key is read from the
# GEMINI_API_KEY environment variable at start time and never written to a file.
#
#   pwsh -NoProfile -File _local\start-openui.ps1            # both
#   pwsh -NoProfile -File _local\start-openui.ps1 -Only docs
#   pwsh -NoProfile -File _local\start-openui.ps1 -Only example -Model gemini-3.1-flash-lite
#
# Stop with _local\stop-openui.ps1 (kills by PID only).

param(
    [ValidateSet('all', 'docs', 'example')]
    [string]$Only = 'all',
    [int]$DocsPort = 3210,
    [int]$ExamplePort = 3220,
    # 2026-12-17 free tier: 3.5-flash ~2-3 min per card (often fails), 3.5-flash-lite ~14 s, 3.1-flash-lite ~4 s (weaker output)
    [string]$Model = 'gemini-3.5-flash-lite',
    [string]$BaseUrl = 'https://generativelanguage.googleapis.com/v1beta/openai/'
)

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$runDir = Join-Path $env:LOCALAPPDATA 'openui-vn-lab'
New-Item -ItemType Directory -Force $runDir | Out-Null

# Telemetry off: lang-core install/runtime, OpenUI CLI, Next.js.
$env:DO_NOT_TRACK = '1'
$env:OPENUI_TELEMETRY_DISABLED = '1'
$env:NEXT_TELEMETRY_DISABLED = '1'

function Start-NextApp([string]$name, [string]$dir, [int]$port) {
    $busy = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue
    if ($busy) { Write-Host "[$name] port $port already in use (PID $($busy[0].OwningProcess)), skipped"; return }
    $out = Join-Path $runDir "$name.out.log"
    $err = Join-Path $runDir "$name.err.log"
    $p = Start-Process -FilePath node -ArgumentList 'node_modules/next/dist/bin/next', 'dev', '-p', "$port" `
        -WorkingDirectory $dir -WindowStyle Hidden -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    Set-Content -Path (Join-Path $runDir "$name.pid") -Value $p.Id
    Write-Host "[$name] PID $($p.Id) -> http://localhost:$port  (log: $out)"
}

if ($Only -in 'all', 'docs') {
    Start-NextApp 'docs' (Join-Path $repo 'docs') $DocsPort
}

if ($Only -in 'all', 'example') {
    $key = $env:GEMINI_API_KEY
    if (-not $key) { $key = [Environment]::GetEnvironmentVariable('GEMINI_API_KEY', 'User') }
    if (-not $key) { throw 'GEMINI_API_KEY is not set (process or user environment).' }
    $env:OPENAI_API_KEY = $key
    $env:OPENAI_BASE_URL = $BaseUrl
    $env:OPENAI_MODEL = $Model
    Start-NextApp 'example' (Join-Path $repo 'templates\openui-self-hosted') $ExamplePort
}

Write-Host 'First page load compiles for 1-2 minutes. Stop with _local\stop-openui.ps1'
