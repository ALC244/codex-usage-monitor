# Windows guide

[Back to the README](../README.md)

Codex Status is a native Windows quota monitor built with PowerShell/WPF and a small C# launcher. It uses Node.js built-ins to read local Codex logs. The original CLI and optional Electron app remain available; see [upstream documentation](UPSTREAM.md).

## Build and launch

From the repository root:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Build-Launcher.ps1
.\windows\CodexStatus.exe
```

The executable is built locally and excluded from Git. Keep it with the project files. Use `windows/Launch Codex Status.cmd` or `windows/Launch Codex Status.vbs` as alternative launchers.

Requirements: Windows x64, Windows PowerShell 5.1, .NET Framework 4.7.2 or later, and Node.js 18 or later. No npm installation is required for the native app.

The launcher looks for Node.js in PATH, then checks the local path saved at build time, then supported Codex runtime packages. If a Codex update removes that saved runtime, rebuild the launcher from Codex or install Node.js in PATH.

## Window and tray behavior

- **Always on top** keeps the window above other apps.
- **Refresh** rereads the local logs immediately. Automatic rereading runs every five seconds.
- **Close** or **Minimize** hides the window while monitoring continues.
- **Left-click the tray icon** to restore the window; **right-click → Quit** to exit completely.
- Launching the executable again restores the existing instance.
- All reset dates use your local Windows time. Month names in the interface are displayed in English.

## Desktop shortcut and startup

```powershell
# Create a desktop shortcut and enable launch at sign-in.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Install-Shortcuts.ps1

# Enable startup without creating a desktop shortcut.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Enable

# Inspect or disable startup.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Status
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Disable
```

The startup shortcut belongs to the current user and passes `--start-minimized`, leaving the app in the system tray. Windows may put the icon in its hidden-icons area. No Windows service is installed. Recreate shortcuts if you move the project folder.

## Data sources and limitations

The reader scans `sessions` and `archived_sessions` under `CODEX_HOME`, or `%USERPROFILE%/.codex` when that variable is unset. It selects the newest timestamp for each reported quota category across all local conversations. Percentages are not added together.

The initial scan reads existing logs; later scans process appended data. Non-quota lines larger than 1 MiB are skipped. The reader emits only quota fields and does not read `auth.json`, send conversation data, or call any network or model endpoint.

The values are snapshots written by Codex. **Refresh does not query the account server.** Snapshots older than 15 minutes are marked old. After a reset deadline, usage becomes unknown until a new snapshot arrives. Usage from another machine is visible only after a local snapshot reflects it.

Window durations come from the logs, commonly 5 hours and 7 days. The app does not infer a separate daily quota, message allowance, or subscription cost. If several accounts use the same Codex data folder, old snapshots cannot reliably be attributed to the currently signed-in account; use a separate `CODEX_HOME` per account.

## JSON output

```powershell
node bin/codex-quota.js
node bin/codex-quota.js --watch
node bin/codex-quota.js --codex-home "C:\path\to\.codex"
```

`--watch` emits one JSON object per line every five seconds. A line on stdin triggers a refresh; closing stdin stops the process. Fields distinguish reader time (`generatedAt`), snapshot time (`observedAt`), last reported usage, remaining percentage, expired windows, and old snapshots.

## Safe screenshots and smoke tests

```powershell
.\windows\CodexStatus.exe --demo
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File windows/Codex-Status.ps1 -SmokeTest -Demo
node --test test/*.test.js
```

Demo mode is labeled **DEMO** and uses fictional values without reading real sessions or launching Node. Its close button exits the demo instance. The smoke test opens the real window briefly, renders a snapshot, then exits. Omit `-Demo` only when you intend to test against real local logs.

Real screenshots and JSON output can reveal your usage. The screenshot published in this repository uses demo data only. Local credentials, real sessions, logs, shortcuts, and runtime paths are excluded from Git.
