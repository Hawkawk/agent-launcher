<div align="center">

<img src="docs/images/icon.png" width="128" alt="Agent Launcher icon">

# Agent Launcher

**Launch your AI coding CLIs in Ghostty with one keystroke**

Pick an agent, hit Return, and it starts in a new Ghostty window (or tab), right inside its own working directory.

[![macOS 26+](https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white)](#installation)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)](#)
[![Ghostty](https://img.shields.io/badge/terminal-Ghostty-3551F3)](https://ghostty.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

[简体中文](README.md) · English

<img src="docs/images/hero.png" alt="Agent Launcher main panel" width="100%">

<sub>The UI is in Simplified Chinese.</sub>

</div>

---

## Why

If you juggle several AI coding CLIs (Claude Code, Codex, OpenCode, Pi, Antigravity, …), every session starts the same way: open a terminal, `cd` into the right folder, type the command. Agent Launcher turns that into a single keystroke:

```text
⌘`  →  ↓↓  →  ↩     is the same as     cd ~/workspace/codex_cli && codex
```

## Features

| | |
|---|---|
| 🚀 **Fast launch** | Spotlight-style panel: type to filter, ↑↓ to select, ↩ to launch, ⌘1–9 to jump |
| 🪟 **Window or tab** | Opens a new Ghostty window by default; hold ⌘ for a new tab in the front window (swappable in Settings) |
| 📂 **Per-agent directory** | Each CLI has its own working directory, created automatically if missing |
| 🧭 **Three entry points** | Main panel, menu bar popover, and the Dock icon's right-click menu |
| ⌨️ **Global hotkey** | Summon the panel from any app with a shortcut you record |
| 🎨 **Visual editor** | Add, remove, reorder, rename; pick a pixel mascot and an accent color |
| 🧊 **Native** | Pure Swift + SwiftUI, Liquid Glass, template menu bar icon that adapts to light/dark |
| ⚙️ **The basics** | Launch at login, hide the Dock or menu bar icon, live-reloaded config file |

## Screenshots

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/images/tray.png" alt="Menu bar popover"><br><sub><b>Menu bar</b>: click the rocket for a compact list</sub></td>
    <td width="50%" align="center"><img src="docs/images/dock.png" alt="Dock menu"><br><sub><b>Dock menu</b>: launch without opening a window</sub></td>
  </tr>
</table>

<p align="center"><img src="docs/images/settings-cli.png" width="760" alt="Settings: CLI list"><br><sub><b>Settings › CLI list</b>: visual editor with live preview</sub></p>

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/images/settings-general.png" alt="Settings: General"><br><sub><b>Settings › General</b></sub></td>
    <td width="50%" align="center"><img src="docs/images/settings-about.png" alt="Settings: About"><br><sub><b>Settings › About</b></sub></td>
  </tr>
</table>

## Installation

### Requirements

- **macOS 26 (Tahoe) or later** (uses Liquid Glass)
- **[Ghostty](https://ghostty.org)** with AppleScript support (tested with 1.4.0)
- The CLIs you want to launch, installed and on your `PATH`

### Option 1: Download a release (Apple Silicon)

1. Download `Agent-Launcher-<version>-arm64.dmg` from [Releases](../../releases/latest), open it, and drag `Agent Launcher.app` onto the Applications shortcut. (A `.zip` with the same app is also provided.)
2. The app is ad-hoc signed and not notarized, so Gatekeeper blocks the first launch. Remove the quarantine flag:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/Agent Launcher.app"
   ```

   Or right-click the app → Open, then choose "Open Anyway" in System Settings › Privacy & Security.

### Option 2: Build from source

Requires Xcode 26 or the Command Line Tools (Swift 6 + macOS 26 SDK).

```bash
git clone https://github.com/Hawkawk/agent-launcher.git
cd agent-launcher
./build.sh
```

`build.sh` builds in release mode, assembles the `.app`, ad-hoc signs it, and installs it to `~/Applications/Agent Launcher.app` (quitting the running copy first).

## Usage

The main panel opens on first launch. After that, use the **Dock icon, the menu bar rocket, or your global hotkey**.

| Key | Action |
|---|---|
| Type | Filter by name, command or directory |
| `↑` / `↓` | Move selection |
| `↩` | Launch with the default mode (new window) |
| `⌘` `↩` / ⌘-click | Launch with the other mode (new tab) |
| `⌘1` – `⌘9` | Launch item 1–9 |
| `Esc` | Close the panel |
| `⌘O` | Open the main panel (from the popover) |
| `⌘,` | Settings |
| `⌘Q` | Quit |
| Custom | Global hotkey to show the panel (record it in Settings › General) |

> "New tab" only applies when Ghostty already has a window open; otherwise a new window is used.

## Configuring agents

Use **Settings › CLI list**, or edit the config file directly; it is reloaded the next time the panel opens:

```text
~/Library/Application Support/AgentLauncher/agents.json
```

```json
[
  {"name": "Claude", "command": "claude", "directory": "~/workspace/claude", "mascot": "claude", "tint": "#E08A6A"},
  {"name": "Codex", "command": "codex", "directory": "~/workspace/codex_cli", "mascot": "codex", "tint": "#D6DAE2"}
]
```

| Field | Required | Description |
|---|:---:|---|
| `name` | ✅ | Display name |
| `command` | ✅ | Command to run, arguments allowed (e.g. `claude --continue`) |
| `directory` | ✅ | Working directory; `~` is expanded; created if missing |
| `mascot` | | Icon name: any file name in [`mascots/`](mascots) without `.gif`. Empty = terminal icon |
| `tint` | | Accent color, `#RRGGBB` |

## How it works

No keystroke simulation: Agent Launcher drives Ghostty's own AppleScript API.

```applescript
tell application id "com.mitchellh.ghostty"
    set cfg to new surface configuration
    set initial working directory of cfg to "/Users/you/workspace/claude"
    set initial input of cfg to "claude" & return
    new window with configuration cfg          -- or: new tab in front window with configuration cfg
end tell
```

The command is typed into your normal shell, so your `PATH`, aliases and shell config all apply. If Ghostty isn't running it is launched first, and the empty window it opens on cold start is closed.

## Permissions

| Permission | Why |
|---|---|
| **Automation → Ghostty** | Asked the first time you launch an agent. Required to control Ghostty |
| **Login item** | Only if you enable "Launch at login" |

No network access, no telemetry, no Accessibility or Screen Recording permission. The global hotkey uses Carbon's `RegisterEventHotKey`.

## Troubleshooting

- **"No permission to control Ghostty"**: enable Ghostty for Agent Launcher in System Settings › Privacy & Security › Automation, or reset with `tccutil reset AppleEvents local.hawk.agent-launcher` and launch again.
- **`command not found` in Ghostty**: make sure the CLI runs in a regular Ghostty window (`which claude`) and its path is in your shell profile.
- **Old icon in the Dock after updating**: remove the app from the Dock and add it again, or run `killall Dock`.
- **Other terminals?** Only Ghostty for now. The launch logic is isolated in [`GhosttyLauncher.swift`](Sources/AgentLauncher/GhosttyLauncher.swift); PRs welcome.

## Development

```bash
./build.sh                                   # build + install
APP="$HOME/Applications/Agent Launcher.app/Contents/MacOS/AgentLauncher"
"$APP" --snapshot panel.png                  # offscreen render of the panel (2x PNG)
"$APP" --snapshot tray.png --compact         # menu bar popover
"$APP" --snapshot cli.png --settings cli     # settings: general | cli | about
tools/package.sh                             # build release .dmg and .zip into build/
docs/src/render.sh                           # regenerate README images (needs Google Chrome)
swift tools/make-icon.swift R1 icon.png      # draw the app icon
```

System frameworks only, no third-party dependencies. All view state lives in `@Observable` models, so it builds with just the Command Line Tools. If you distribute a fork, change the bundle ID (`local.hawk.agent-launcher`) in `Info.plist`.

## Credits

- Pixel mascots from [wxtsky/CodeIsland](https://github.com/wxtsky/CodeIsland) (MIT, see [`mascots/LICENSE-CodeIsland.txt`](mascots/LICENSE-CodeIsland.txt)).
- [Ghostty](https://ghostty.org) for its AppleScript support.

## License

[MIT](LICENSE) © 2026 Hawkawk
