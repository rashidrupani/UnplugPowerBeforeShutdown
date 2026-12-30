$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$files = @(
    (Join-Path $root 'src\UnplugPowerBeforeShutdown.ps1'),
    (Join-Path $root 'Watchdog.ps1'),
    (Join-Path $root 'Install.ps1'),
    (Join-Path $root 'Uninstall.ps1')
)
$failed = $false

foreach ($file in $files) {
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file, [ref]$tokens, [ref]$errors)

    if ($errors.Count -gt 0) {
        $failed = $true
        Write-Host "FAIL: $file"
        $errors | ForEach-Object { Write-Host $_.Message }
    } else {
        Write-Host "PASS: $file"
    }
}

if ($failed) { exit 1 }
Write-Host 'All PowerShell files passed parser validation.'
