# UnplugPowerBeforeShutdown

A small Windows utility that reminds you to unplug the AC adapter before shutting down your laptop.

## Behaviour
- AC adapter connected: cancels the normal shutdown request and displays a warning.
- AC adapter disconnected: allows shutdown to continue.
- Power state unknown: cancels shutdown as a precaution and explains why.

It checks whether AC power is connected, not whether the battery is charging. It can warn even when the battery is full.

## Limitations
This is a per-user Windows session helper, not a system service or firmware control. It is designed for ordinary interactive shutdown and sign-out requests delivered to the user's desktop session. It cannot guarantee protection against forced shutdowns, power loss, battery removal, firmware actions, or shutdown methods that bypass normal session notification. Windows may offer a force-shutdown option that overrides cancellation. Test on your own Windows setup before relying on it.

## Requirements
- Windows 10 or Windows 11
- Windows PowerShell 5.1
- Signed-in interactive user session
- No administrator rights required for per-user installation

## Install
1. Download or clone this repository.
2. Open PowerShell in the project folder.
3. Run: Set-ExecutionPolicy -Scope Process Bypass
4. Run: .\Install.ps1

The installer copies the helper to the current user's LOCALAPPDATA folder, starts it, and registers it for the next sign-in. It removes the old ChargerShutdownGuard startup entry from the earlier prototype.

## Verify
Run this in PowerShell:
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" | Where-Object { $_.CommandLine -like '*UnplugPowerBeforeShutdown.ps1*' } | Select-Object ProcessId,CommandLine

## Uninstall
Run .\Uninstall.ps1 from the project folder. This removes the startup entry, stops the helper, and deletes its installed copy.

## Tests
Run .\tests\Test-Syntax.ps1. This validates PowerShell syntax only. It does not simulate Windows shutdown messages or prove shutdown cancellation on every Windows build.

## How it works
The helper creates a hidden Windows Forms top-level window and handles WM_QUERYENDSESSION. It calls the Windows GetSystemPowerStatus API and checks ACLineStatus: 0 means offline, 1 means online, and 255 means unknown. When AC is online, it returns FALSE for the shutdown query. It does not inspect, collect, or transmit personal data and makes no network connections.

## Security and privacy
- No network access or telemetry.
- No credentials, tokens, or personal identifiers.
- Installs under the current user's local application data directory.
- Uses a per-user Run registry value.
- Does not require administrator privileges.

## License
MIT. See LICENSE.

Provided as-is, without warranty. Windows shutdown behavior varies by version and shutdown path. Do not rely on this utility as a safety-critical control.
