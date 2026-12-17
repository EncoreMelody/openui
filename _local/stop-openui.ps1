# Stop the servers started by start-openui.ps1, by PID only.
#   pwsh -NoProfile -File _local\stop-openui.ps1               # both
#   pwsh -NoProfile -File _local\stop-openui.ps1 -Only example
param(
    [ValidateSet('all', 'docs', 'example')]
    [string]$Only = 'all'
)
$runDir = Join-Path $env:LOCALAPPDATA 'openui-vn-lab'
$names = if ($Only -eq 'all') { @('docs', 'example') } else { @($Only) }
foreach ($name in $names) {
    $pidFile = Join-Path $runDir "$name.pid"
    if (-not (Test-Path $pidFile)) { continue }
    $procId = [int](Get-Content $pidFile)
    if (Get-Process -Id $procId -ErrorAction SilentlyContinue) {
        taskkill /PID $procId /T /F | Out-Null
        Write-Host "[$name] stopped PID $procId"
    } else {
        Write-Host "[$name] PID $procId not running"
    }
    Remove-Item $pidFile -Confirm:$false
}
