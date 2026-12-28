# Contributing

Thanks for helping improve UnplugPowerBeforeShutdown.

## Before submitting a change
- Keep the utility focused on preventing ordinary shutdown while AC power is connected.
- Avoid adding telemetry, network calls, credentials, or unnecessary permissions.
- Preserve compatibility with Windows PowerShell 5.1 unless a change is explicitly documented.
- Update the README when user-visible behaviour or installation steps change.

## Validation
Run:

    .\tests\Test-Syntax.ps1

Any change to shutdown handling must also include a clear manual test plan. Do not claim shutdown protection works on a Windows version or shutdown path that has not been tested.

## Pull requests
Explain the problem, the change, the Windows version tested, and the result of the manual shutdown tests. Never include personal paths, usernames, logs containing personal information, or credentials.
