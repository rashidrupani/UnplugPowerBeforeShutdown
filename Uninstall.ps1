[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$taskName = 'UnplugPowerBeforeShutdown Watchdog'
$installDir = Join-Path $env:LOCALAPPDATA 'UnplugPowerBeforeShutdown'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $runKey -Name 'UnplugPowerBeforeShutdown' -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $runKey -Name 'ChargerShutdownGuard' -ErrorAction SilentlyContinue

Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object {
        $_.CommandLine -and (
            $_.CommandLine.Contains('UnplugPowerBeforeShutdown.ps1') -or
            $_.CommandLine.Contains('Watchdog.ps1') -or
            $_.CommandLine.Contains('ChargerShutdownGuard.ps1')
        )
    } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

if (Test-Path -LiteralPath $installDir) {
    Remove-Item -LiteralPath $installDir -Recurse -Force
}

Write-Host 'UnplugPowerBeforeShutdown removed.' -ForegroundColor Green
