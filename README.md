## 👤 Author

**Rashid Rupani**
- GitHub: [@rashidrupani](https://github.com/rashidrupani)
- X: [rashidrupani](https://x.com/rashidrupani)
- Instagram [rashidrupani](https://instagram.com/rashidrupani)
- YouTube [rashidrupani](https://youtube.com/rashidrupani)
- Website: [ouchh.com](https://ouchh.com)



# UnplugPowerBeforeShutdown

A small Windows utility that reminds you to unplug the AC adapter before shutting down your laptop.

## Behaviour

- AC adapter connected: cancels the normal shutdown request and displays a warning.
- AC adapter disconnected: allows shutdown to continue.
- Power state unknown: cancels shutdown as a precaution and explains why.

It checks whether AC power is connected, not whether the battery is charging. It can warn even when the battery is full.

## Reliability and automatic recovery

The installer registers a per-user Windows Task Scheduler task named **UnplugPowerBeforeShutdown Watchdog**.

- Starts automatically when the user signs in.
- Checks every 15 seconds whether the shutdown protection process is running.
- Restarts the protection process if it exits or crashes.
- Configures Task Scheduler to restart the watchdog if the watchdog itself exits.
- Writes restart and error events to %LOCALAPPDATA%\UnplugPowerBeforeShutdown\watchdog.log.

The watchdog and protection process run in the signed-in user's interactive session. This is necessary because the protection window must receive Windows session shutdown notifications. No administrator rights are required for the per-user task.

## Limitations

This is a per-user Windows session helper, not a system service or firmware control. It is designed for ordinary interactive shutdown and sign-out requests delivered to the user's desktop session. It cannot guarantee protection against forced shutdowns, power loss, battery removal, firmware actions, or shutdown methods that bypass normal session notification. Windows may offer a force-shutdown option that overrides cancellation. Test on your own Windows setup before relying on it.

The watchdog improves process availability, but it cannot guarantee that Windows will deliver a shutdown notification or that every shutdown path can be blocked.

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

The installer copies the guard and watchdog scripts to the current user's LOCALAPPDATA folder, registers the watchdog task, and starts protection. It removes the older Run-key startup entries from earlier versions.

## Verify

Check that the guard process is running:

~~~powershell
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object { $_.CommandLine -like '*UnplugPowerBeforeShutdown.ps1*' } |
    Select-Object ProcessId, CommandLine
~~~

Check the watchdog task:

~~~powershell
Get-ScheduledTask -TaskName 'UnplugPowerBeforeShutdown Watchdog' |
    Select-Object TaskName, State
~~~

View watchdog events:

~~~powershell
Get-Content "$env:LOCALAPPDATA\UnplugPowerBeforeShutdown\watchdog.log" -Tail 30
~~~

## Uninstall

Run .\Uninstall.ps1 from the project folder. This unregisters the watchdog task, stops the helper processes, and deletes the installed copy.

## Tests

Run .\tests\Test-Syntax.ps1. This validates PowerShell syntax only. It does not simulate Windows shutdown messages or prove shutdown cancellation on every Windows build.

## How it works

The guard creates a hidden Windows Forms top-level window and handles WM_QUERYENDSESSION. It calls the Windows GetSystemPowerStatus API and checks ACLineStatus: 0 means offline, 1 means online, and 255 means unknown. When AC is online, it returns FALSE for the shutdown query.

The watchdog is a separate PowerShell process that checks for the guard every 15 seconds and starts it again if it is missing. It also relies on Task Scheduler's restart-on-failure setting.

It does not inspect, collect, or transmit personal data and makes no network connections.

## Security and privacy

- No network access or telemetry.
- No credentials, tokens, or personal identifiers.
- Installs under the current user's local application data directory.
- Uses a per-user Task Scheduler task.
- Does not require administrator privileges.

## License

MIT. See LICENSE.



<div align="center">

Made with ❤️ by **[Ouchh.com Studio](https://ouchh.com)** — Rashid Rupani

⭐ **If you enjoyed this, a star on the repo helps other people find it.**

</div>


Provided as-is, without warranty. Windows shutdown behavior varies by version and shutdown path. Do not rely on this utility as a safety-critical control.
