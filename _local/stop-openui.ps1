# Stop the servers started by start-openui.ps1, by PID only.
$runDir = Join-Path $env:LOCALAPPDATA 'openui-vn-lab'
foreach ($name in 'docs', 'example') {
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
