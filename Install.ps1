[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'src\UnplugPowerBeforeShutdown.ps1'
$watchdogSource = Join-Path $PSScriptRoot 'Watchdog.ps1'
$installDir = Join-Path $env:LOCALAPPDATA 'UnplugPowerBeforeShutdown'
$target = Join-Path $installDir 'UnplugPowerBeforeShutdown.ps1'
$watchdogTarget = Join-Path $installDir 'Watchdog.ps1'
$taskName = 'UnplugPowerBeforeShutdown Watchdog'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$powerShell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

if (-not (Test-Path -LiteralPath $source)) { throw "Source not found: $source" }
if (-not (Test-Path -LiteralPath $watchdogSource)) { throw "Watchdog not found: $watchdogSource" }

New-Item -ItemType Directory -Path $installDir -Force | Out-Null

# Stop any previous copies before replacing installed files.
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object {
        $_.CommandLine -and (
            $_.CommandLine.Contains('ChargerShutdownGuard.ps1') -or
            $_.CommandLine.Contains('UnplugPowerBeforeShutdown.ps1') -or
            $_.CommandLine.Contains('Watchdog.ps1')
        )
    } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

Unregister-ScheduledTask -TaskName $taskName -Confirm:$false -ErrorAction SilentlyContinue
Copy-Item -LiteralPath $source -Destination $target -Force
Copy-Item -LiteralPath $watchdogSource -Destination $watchdogTarget -Force

# Remove the older Run-key launcher to avoid duplicate instances.
Remove-ItemProperty -Path $runKey -Name 'ChargerShutdownGuard' -ErrorAction SilentlyContinue
Remove-ItemProperty -Path $runKey -Name 'UnplugPowerBeforeShutdown' -ErrorAction SilentlyContinue

$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$action = New-ScheduledTaskAction -Execute $powerShell -Argument ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $watchdogTarget + '"')
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

Register-ScheduledTask -TaskName $taskName -Description 'Keeps UnplugPowerBeforeShutdown running in the signed-in user session.' -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

Start-ScheduledTask -TaskName $taskName
Start-Sleep -Seconds 5

$running = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($target) } |
    Select-Object -First 1

if (-not $running) {
    $taskInfo = Get-ScheduledTaskInfo -TaskName $taskName -ErrorAction SilentlyContinue
    throw "Watchdog task was registered but the guard process was not detected. Task last result: $($taskInfo.LastTaskResult). Check Task Scheduler and $installDir\watchdog.log."
}

Write-Host 'Installed. Shutdown protection is running and will be monitored automatically.' -ForegroundColor Green
Write-Host "Guard process ID: $($running.ProcessId)"
Write-Host "Watchdog task: $taskName"
Write-Host "Installed files: $installDir"
