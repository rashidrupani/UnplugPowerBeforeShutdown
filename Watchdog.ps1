[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$guardPath = Join-Path $PSScriptRoot 'UnplugPowerBeforeShutdown.ps1'
$powerShell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$logPath = Join-Path $PSScriptRoot 'watchdog.log'

function Write-WatchdogLog {
    param([string]$Message)
    try {
        Add-Content -LiteralPath $logPath -Value ("{0:u} {1}" -f (Get-Date), $Message) -ErrorAction Stop
    } catch {
        # Logging must never stop protection.
    }
}

if (-not (Test-Path -LiteralPath $guardPath)) {
    Write-WatchdogLog "Guard script missing: $guardPath"
    exit 1
}

while ($true) {
    try {
        $running = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
            Where-Object {
                $_.ProcessId -ne $PID -and
                $_.CommandLine -and
                $_.CommandLine.Contains($guardPath)
            } |
            Select-Object -First 1

        if (-not $running) {
            Start-Process -FilePath $powerShell -ArgumentList @(
                '-NoProfile',
                '-WindowStyle', 'Hidden',
                '-ExecutionPolicy', 'Bypass',
                '-File', $guardPath
            ) -WindowStyle Hidden
            Write-WatchdogLog 'Started shutdown protection process.'
        }
    } catch {
        Write-WatchdogLog ("Watchdog error: " + $_.Exception.Message)
    }

    Start-Sleep -Seconds 15
}
