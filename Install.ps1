[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$source=Join-Path $PSScriptRoot 'src\UnplugPowerBeforeShutdown.ps1'
$installDir=Join-Path $env:LOCALAPPDATA 'UnplugPowerBeforeShutdown'
$target=Join-Path $installDir 'UnplugPowerBeforeShutdown.ps1'
$runKey='HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
if (-not (Test-Path -LiteralPath $source)) { throw "Source not found: $source" }
New-Item -ItemType Directory -Path $installDir -Force | Out-Null
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -and ($_.CommandLine.Contains('ChargerShutdownGuard.ps1') -or $_.CommandLine.Contains('UnplugPowerBeforeShutdown.ps1')) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Copy-Item -LiteralPath $source -Destination $target -Force
New-Item -Path $runKey -Force | Out-Null
Remove-ItemProperty -Path $runKey -Name 'ChargerShutdownGuard' -ErrorAction SilentlyContinue
$exe=Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$cmd='"'+$exe+'" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "'+$target+'"'
Set-ItemProperty -Path $runKey -Name 'UnplugPowerBeforeShutdown' -Value $cmd
Start-Process -FilePath $exe -ArgumentList @('-NoProfile','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File',$target) -WindowStyle Hidden
Start-Sleep -Seconds 2
$running=Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -and $_.CommandLine.Contains('UnplugPowerBeforeShutdown.ps1') }
if (-not $running) { Remove-ItemProperty -Path $runKey -Name 'UnplugPowerBeforeShutdown' -ErrorAction SilentlyContinue; throw 'Guard failed to start; startup registration rolled back.' }
Write-Host 'Installed and running for this user.' -ForegroundColor Green
Write-Host "Installed file: $target"
