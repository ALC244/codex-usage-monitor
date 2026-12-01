<p align="center">
  <img src="windows/assets/codex-status.svg" width="64" height="64" alt="Codex Status icon">
</p>

<h1 align="center">Codex Status</h1>
<p align="center"><strong>Your Codex usage, in a compact Windows app.</strong></p>
<p align="center">Monochrome interface · System tray · Local data</p>

<p align="center">
  <img alt="Windows 10 and 11 x64" src="https://img.shields.io/badge/Windows-10%20%2F%2011%20x64-202020?style=flat-square">
  <img alt="Node.js 18 or later" src="https://img.shields.io/badge/Node.js-%E2%89%A5%2018-202020?style=flat-square">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-202020?style=flat-square"></a>
</p>

**Codex Status** keeps used quotas, remaining percentages, and upcoming reset times within reach on your Windows desktop. Progress bars fill as you use your quota.

This fork adds a **native Windows WPF app** to [harveyxiacn’s codex-usage-monitor](https://github.com/harveyxiacn/codex-usage-monitor). The original CLI, hooks, and Electron app are retained. This is an independent community project, not affiliated with OpenAI.

<p align="center">
  <img src="docs/images/codex-status-windows.jpg" width="476" alt="Codex Status showing a monochrome interface with 5-hour and 7-day usage windows">
</p>
<p align="center"><em>Actual app screenshot in demo mode. All values are fictional; no account data is used.</em></p>

## Features

| Feature | What it does |
| --- | --- |
| **Usage at a glance** | Shows the used percentage and a filling progress bar, with remaining quota underneath. |
| **Quota windows** | Separate cards for the windows reported by Codex, including 5 hours and 7 days when available. |
| **Reset countdown** | Shows the local reset date and time, plus the time until the reported reset. |
| **System tray** | Monochrome icon near the clock, click to reopen, and a Quit menu item. |
| **Close to tray** | Closing or minimizing hides the window while monitoring continues. |
| **Always on top** | Optional setting to keep the window above other apps. |
| **Windows startup** | Optional launch at sign-in, hidden in the system tray. |
| **Single instance** | Launching the app again restores the existing window instead of creating a duplicate. |
| **Automatic refresh** | Rereads local snapshots every 5 seconds, with a manual Refresh button. |
| **Multiple conversations** | Uses the newest quota snapshot across local sessions without adding their percentages together. |
| **Old snapshots** | Marks snapshots older than 15 minutes and waits for a new snapshot after a reset deadline. |
| **JSON output** | Standalone command for integrating quota data with another local tool. |

## Quick start

### Requirements

- Windows 10 or 11 **x64**, with Windows PowerShell 5.1 and .NET Framework 4.7.2 or later.
- **Node.js 18 or later** in your PATH. The runtime bundled with some Codex installations is also detected automatically.
- Local Codex session logs containing quota events. Accounts or modes that do not report those events remain in the waiting state.

The native app requires **neither Electron nor npm install**. This repository contains source code: build the small `.exe` launcher locally using the .NET Framework compiler included with Windows.

```powershell
git clone https://github.com/ALC244/codex-usage-monitor.git
cd codex-usage-monitor
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Build-Launcher.ps1
.\windows\CodexStatus.exe
```

You can also use `windows/Launch Codex Status.cmd` or `windows/Launch Codex Status.vbs`. Normal use does not require administrator privileges.

Keep the executable alongside the project files: it loads the interface and reader from this folder. The `ExecutionPolicy Bypass` argument applies to the launched process; it does not change the global Windows PowerShell execution policy.

## Everyday use

- **Refresh** rereads the local quota snapshots immediately.
- **Always on top** keeps the window above other applications.
- **Close / Minimize** hides the window and keeps the tray icon available.
- **Left-click the tray icon** to restore the window.
- **Right-click → Quit** to stop the app and its log reader.

Windows may place the tray icon in the hidden-icons area.

### Desktop shortcut and Windows startup

To create a desktop shortcut and enable launch at sign-in:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Install-Shortcuts.ps1
```

To manage startup separately:

```powershell
# Enable: start hidden in the system tray at sign-in.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Enable

# Check the current setting.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Status

# Disable.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/Set-Autostart.ps1 -Action Disable
```

These commands manage shortcuts for the current Windows user. No Windows service is installed. If you move the project folder, recreate the shortcuts from the new location.

### Demo mode

```powershell
.\windows\CodexStatus.exe --demo
```

Demo mode shows fictional values labeled **DEMO**, without reading sessions or starting the Node reader. Use it to explore the interface or take screenshots without exposing real usage. Closing the demo window exits that demo instance.

## How quotas are read

The reader scans JSONL files in `sessions` and `archived_sessions`, under `CODEX_HOME` or, by default, `%USERPROFILE%/.codex`. It extracts `token_count` events containing `rate_limits` and selects the newest snapshot by its timestamp. Different quota categories remain separate.

**These are local snapshots, not live account queries.** Refresh rereads files; it does not request new data from the server.

- Window durations come from the snapshots. A separate daily quota is not calculated when Codex does not report one.
- Usage on another machine becomes visible only when a new local snapshot reflects it.
- After a reported reset deadline, the percentage becomes “—” until a fresh snapshot arrives. The app does not invent a reset to 0% usage.
- When several accounts share one Codex folder, an old snapshot cannot reliably be attributed to the current account. Use a separate `CODEX_HOME` for each account.
- Changes to the Codex log format may require an update to the reader.

## Privacy

The native monitor runs locally: **no network calls, no telemetry, no API key to supply, and no model requests**. It does not read `auth.json`.

Conversation logs are scanned locally to extract quota information; only the required quota fields are passed to the interface. Authentication files, real session logs, runtime paths, and Windows shortcuts are excluded from Git. The README screenshot uses demo data only.

Displayed values and JSON output can still reveal your usage: review screenshots before sharing them. See the [Windows guide](docs/WINDOWS.md) for additional details.

## JSON output and development

```powershell
# One snapshot.
node bin/codex-quota.js

# One JSON object per line, every 5 seconds.
node bin/codex-quota.js --watch

# A custom Codex data folder.
node bin/codex-quota.js --codex-home "C:\path\to\.codex"

# Node tests, with no npm dependencies.
node --test test/*.test.js

# Window smoke test using demo data.
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File windows/Codex-Status.ps1 -SmokeTest -Demo
```

The JSON distinguishes `generatedAt` (reader time), `observedAt` (snapshot time), `usedPercent`, `remainingPercent`, `expired`, and `stale`. In `--watch` mode, a line on stdin triggers a refresh; closing stdin stops the reader.

### Project layout

| Path | Purpose |
| --- | --- |
| `windows/` | WPF window, C# launcher, icons, and shortcut installers. |
| `lib/quota.js` | Incremental quota snapshot reader. |
| `bin/codex-quota.js` | JSON command used by the native window. |
| `test/` | Reader, CLI, and upstream tests, using synthetic fixtures. |
| `desktop/` | Original optional Electron app. |
| `hooks/`, `.codex-plugin/` | Original Codex CLI integration. |
| `docs/` | Documentation and demo screenshot. |

## Upstream project and license

Based on **[harveyxiacn/codex-usage-monitor](https://github.com/harveyxiacn/codex-usage-monitor)**. This fork adds the native Windows app, a dedicated quota reader, and startup tools. The original CLI and Electron documentation is retained in [docs/UPSTREAM.md](docs/UPSTREAM.md).

Distributed under the **[MIT license](LICENSE)**. The original project’s copyright and license notices are preserved.
