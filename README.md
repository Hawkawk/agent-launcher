<div align="center">

<img src="docs/images/icon.png" width="128" alt="Agent Launcher 图标">

# Agent Launcher

**一键在 Ghostty 里启动你的 AI 编程 CLI**

选一个 Agent，按下回车，它就在 Ghostty 的新窗口（或新标签页）里、在它自己的工作目录中跑起来。

[![macOS 26+](https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white)](#安装)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://swift.org)
[![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)](#)
[![Ghostty](https://img.shields.io/badge/terminal-Ghostty-3551F3)](https://ghostty.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)

简体中文 · [English](README.en.md)

<img src="docs/images/hero.png" alt="Agent Launcher 主面板" width="100%">

</div>

---

## 目录

- [为什么做这个](#为什么做这个)
- [功能](#功能)
- [截图](#截图)
- [安装](#安装)
- [使用](#使用)
- [配置 CLI 列表](#配置-cli-列表)
- [偏好设置](#偏好设置)
- [工作原理](#工作原理)
- [权限说明](#权限说明)
- [常见问题](#常见问题)
- [开发](#开发)
- [致谢](#致谢)
- [许可证](#许可证)

## 为什么做这个

同时用好几个 AI 编程 CLI（Claude Code、Codex、OpenCode、Pi、Antigravity……）时，每次都要开终端 → `cd` 到对应目录 → 敲命令。Agent Launcher 把这一步变成一次按键：

```text
⌘`  →  ↓↓  →  ↩     等同于     cd ~/workspace/codex_cli && codex
```

## 功能

| | |
|---|---|
| 🚀 **快速启动** | 主面板像 Spotlight 一样：输入即搜索，↑↓ 选择，↩ 启动，⌘1–9 直达 |
| 🪟 **新窗口 / 新标签页** | 默认在 Ghostty 新窗口打开，按住 ⌘ 改为当前窗口的新标签页（可在设置里对调） |
| 📂 **各用各的目录** | 每个 CLI 绑定一个工作目录，目录不存在会自动创建 |
| 🧭 **三个入口** | 主面板、菜单栏托盘弹窗、Dock 图标右键菜单，哪个顺手用哪个 |
| ⌨️ **全局快捷键** | 在任何应用里按下自定义快捷键呼出主面板 |
| 🎨 **可视化编辑** | 在设置里增删、拖动排序、改名称 / 命令 / 目录，挑像素 mascot 和主题色 |
| 🧊 **原生体验** | 纯 Swift + SwiftUI，Liquid Glass 材质，深浅色菜单栏自适应的模板图标 |
| ⚙️ **macOS 基础功能** | 登录时启动、隐藏 Dock 图标 / 菜单栏图标、配置文件热加载 |

## 截图

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/images/tray.png" alt="菜单栏托盘"><br><sub><b>菜单栏托盘</b>：单击火箭图标，弹出精简列表</sub></td>
    <td width="50%" align="center"><img src="docs/images/dock.png" alt="Dock 右键菜单"><br><sub><b>Dock 右键菜单</b>：不用打开窗口也能启动</sub></td>
  </tr>
</table>

<p align="center"><img src="docs/images/settings-cli.png" width="760" alt="设置：CLI 列表"><br><sub><b>设置 › CLI 列表</b>：可视化编辑，实时预览</sub></p>

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/images/settings-general.png" alt="设置：通用"><br><sub><b>设置 › 通用</b>：启动、显示、快捷键、终端</sub></td>
    <td width="50%" align="center"><img src="docs/images/settings-about.png" alt="设置：关于"><br><sub><b>设置 › 关于</b></sub></td>
  </tr>
</table>

## 安装

### 系统要求

- **macOS 26 (Tahoe) 或更高版本**（用到了 Liquid Glass）
- **[Ghostty](https://ghostty.org)**，需要支持 AppleScript 的版本（1.4.0 测试通过）
- 你要启动的 CLI 已经装好并在 `PATH` 里（`claude`、`codex`、`opencode`……）

### 方式一：下载 Release（Apple Silicon）

1. 到 [Releases](../../releases/latest) 下载 `Agent-Launcher-<版本>-arm64.dmg`，打开后把 `Agent Launcher.app` 拖到旁边的「Applications」文件夹。（也提供同内容的 `.zip`，解压后拖进「应用程序」即可。）
2. App 是 ad-hoc 签名、没有经过 Apple 公证，第一次打开会被 Gatekeeper 拦下。在终端里去掉隔离属性即可：

   ```bash
   xattr -dr com.apple.quarantine "/Applications/Agent Launcher.app"
   ```

   或者：右键 App → 打开，再到「系统设置 › 隐私与安全性」里点「仍要打开」。

### 方式二：从源码构建

需要 Xcode 26 或 Command Line Tools（Swift 6 + macOS 26 SDK）。

```bash
git clone https://github.com/Hawkawk/agent-launcher.git
cd agent-launcher
./build.sh
```

`build.sh` 会编译 release 版本、组装 `.app`、ad-hoc 签名，然后安装到 `~/Applications/Agent Launcher.app`（如果 App 正在运行会先退出它）。

## 使用

第一次启动时主面板会直接弹出。之后可以通过 **Dock 图标、菜单栏火箭图标或全局快捷键** 打开。

### 快捷键

| 按键 | 作用 |
|---|---|
| 输入文字 | 按名称、命令、目录过滤 |
| `↑` / `↓` | 移动选择 |
| `↩` | 按「默认打开方式」启动（默认：新窗口） |
| `⌘` `↩` / ⌘ + 单击 | 用另一种方式启动（默认：新标签页） |
| `⌘1` – `⌘9` | 直接启动第 1–9 个 |
| `Esc` | 关闭面板 |
| `⌘O` | 打开主窗口（在托盘弹窗中） |
| `⌘,` | 设置 |
| `⌘Q` | 退出 |
| 自定义 | 全局呼出主面板（在「设置 › 通用」里录制，例如 `` ⌘` ``） |

> 「新标签页」只有在 Ghostty 已经开着窗口时才生效，否则会自动改成新窗口。

## 配置 CLI 列表

推荐在 **设置 › CLI 列表** 里可视化编辑：

- `+` / `−` 增删，拖动调整顺序（前 9 个对应 ⌘1–9）
- 名称、命令、工作目录（可以点「选择…」挑文件夹）
- 从 24 个像素 mascot 中挑一个图标，再选一个主题色
- 底部会实时显示将要执行的完整命令

所有改动都写入配置文件：

```text
~/Library/Application Support/AgentLauncher/agents.json
```

也可以直接手改这个文件，App 会在下次打开面板时自动重新读取。默认配置如下：

```json
[
  {"name": "Claude", "command": "claude", "directory": "~/workspace/claude", "mascot": "claude", "tint": "#E08A6A"},
  {"name": "Codex", "command": "codex", "directory": "~/workspace/codex_cli", "mascot": "codex", "tint": "#D6DAE2"},
  {"name": "OpenCode", "command": "opencode", "directory": "~/workspace/opencode", "mascot": "opencode", "tint": "#A9B1BC"},
  {"name": "Pi", "command": "pi", "directory": "~/workspace/Pi", "mascot": "pi", "tint": "#5CC2C7"},
  {"name": "Antigravity", "command": "agy", "directory": "~/workspace/agy", "mascot": "antigravity", "tint": "#B98AF2"}
]
```

| 字段 | 必填 | 说明 |
|---|:---:|---|
| `name` | ✅ | 显示名称 |
| `command` | ✅ | 在终端里执行的命令，可以带参数，比如 `claude --continue` |
| `directory` | ✅ | 工作目录，支持 `~`；不存在会自动创建 |
| `mascot` | | 图标名，取值见 [`mascots/`](mascots) 里的文件名（不含 `.gif`）；留空用终端图标 |
| `tint` | | 主题色，`#RRGGBB`；留空用默认灰色 |

想回到默认列表：设置 › CLI 列表 › `⋯` › 恢复默认列表…。同一个菜单里还有「在 Finder 中显示 agents.json」。

## 偏好设置

| 分组 | 选项 |
|---|---|
| **启动** | 登录时自动启动（开机自启时不弹出主面板，安静地待在菜单栏） |
| **显示** | 在 Dock 中显示图标 / 在菜单栏显示图标（两者至少保留一个） |
| **快捷键与打开方式** | 全局快捷键录制（需包含 ⌘ / ⌥ / ⌃，或使用 F 键；`⌫` 清除，`Esc` 取消）；回车 / 单击时默认在新窗口还是新标签页打开 |
| **终端** | Ghostty 安装状态；一键跳转到「自动化」权限设置 |

## 工作原理

Agent Launcher 不模拟键盘输入，而是调用 Ghostty 自带的 AppleScript 接口，相当于执行：

```applescript
tell application id "com.mitchellh.ghostty"
    set cfg to new surface configuration
    set initial working directory of cfg to "/Users/you/workspace/claude"
    set initial input of cfg to "claude" & return
    new window with configuration cfg          -- 或者: new tab in front window with configuration cfg
end tell
```

- 新会话直接以目标目录作为工作目录启动，然后把命令作为初始输入送进 shell，所以你的 shell 配置、`PATH`、别名都照常生效。
- 如果 Ghostty 还没运行，会先启动它，并关掉它冷启动时自动开出的那个空窗口，只留下 Agent 的窗口。

## 权限说明

| 权限 | 用途 | 何时需要 |
|---|---|---|
| **自动化 → Ghostty** | 通过 AppleScript 让 Ghostty 开窗口并运行命令 | 第一次启动 Agent 时系统会弹窗询问，点「允许」 |
| **登录项** | 登录时自动启动 | 打开对应开关时；如显示「需要批准」，到「系统设置 › 通用 › 登录项」里允许 |

App 不联网、不收集任何数据，也不需要辅助功能或屏幕录制权限。全局快捷键使用 Carbon 的 `RegisterEventHotKey`，不需要监听全部键盘输入。

## 常见问题

<details>
<summary><b>点了没反应 / 提示「没有控制 Ghostty 的权限」</b></summary>

到「系统设置 › 隐私与安全性 › 自动化」，找到 Agent Launcher，打开 Ghostty 的开关。如果列表里没有，可以在终端执行下面的命令重置授权，再启动一次 Agent 让系统重新询问：

```bash
tccutil reset AppleEvents local.hawk.agent-launcher
```
</details>

<details>
<summary><b>Ghostty 打开了，但提示 <code>command not found</code></b></summary>

命令是在 Ghostty 的登录 shell 里执行的，请确认这个 CLI 在终端里能直接运行（例如 `which claude`），并且安装路径写进了 `~/.zshrc` / `~/.zprofile` 的 `PATH`。
</details>

<details>
<summary><b>全局快捷键录不上</b></summary>

快捷键必须包含 ⌘、⌥ 或 ⌃ 之一（F 键除外）；如果和系统或其他 App 的快捷键冲突，设置里会提示注册失败，换一个组合即可。
</details>

<details>
<summary><b>Dock 和菜单栏图标都隐藏了，怎么打开设置？</b></summary>

App 不允许两个都关掉。如果配置异常导致都被关闭，下次启动时会自动恢复菜单栏图标。也可以在 Finder 里再次打开 App，或用全局快捷键呼出面板后按 `⌘,`。
</details>

<details>
<summary><b>更新后 Dock 里还是旧图标</b></summary>

这是 macOS 的图标缓存。把 App 从 Dock 移除后重新拖进去，或执行 `killall Dock`。
</details>

<details>
<summary><b>能支持 iTerm2 / Terminal / WezTerm 吗？</b></summary>

目前只支持 Ghostty。启动逻辑集中在 [`GhosttyLauncher.swift`](Sources/AgentLauncher/GhosttyLauncher.swift)，欢迎 PR 加入其他终端。
</details>

## 开发

### 项目结构

```text
agent-launcher/
├── Package.swift               # SwiftPM 可执行目标（Swift 5 语言模式）
├── Info.plist                  # App 元数据
├── build.sh                    # 编译 → 组装 .app → 签名 → 安装到 ~/Applications
├── icon.icns                   # App 图标
├── mascots/                    # 24 个像素 mascot GIF（来自 CodeIsland，MIT）
├── Sources/AgentLauncher/
│   ├── main.swift              # 入口
│   ├── AppDelegate.swift       # 菜单、面板、托盘、Dock 菜单、键盘处理
│   ├── LauncherPanel.swift     # 无边框浮动面板
│   ├── LauncherView.swift      # 主面板 / 托盘列表界面
│   ├── Agent.swift             # 数据模型 + agents.json 读写
│   ├── GhosttyLauncher.swift   # AppleScript 启动 Ghostty
│   ├── Preferences.swift       # 偏好、全局快捷键、登录项
│   ├── SettingsWindow.swift    # 设置窗口（工具栏标签页）
│   ├── SettingsView.swift      # 通用 / CLI 列表 / 关于 三个页面
│   ├── Mascot.swift            # GIF 解码与动画
│   ├── StatusIcon.swift        # 代码绘制的菜单栏火箭模板图标
│   └── Snapshot.swift          # 离屏渲染界面截图
├── tools/
│   ├── make-icon.swift         # 用代码画 App 图标
│   ├── set-icon.sh             # 生成 icns 并重新构建
│   └── package.sh              # 打 .dmg / .zip 发布包
└── docs/
    ├── images/                 # README 配图
    └── src/                    # 配图源文件和渲染脚本
```

### 常用命令

```bash
./build.sh                                   # 构建并安装
swift build                                  # 只编译（debug）

# 离屏渲染界面（2x 透明底 PNG），不需要屏幕录制权限
APP="$HOME/Applications/Agent Launcher.app/Contents/MacOS/AgentLauncher"
"$APP" --snapshot panel.png                  # 主面板
"$APP" --snapshot tray.png --compact         # 托盘弹窗
"$APP" --snapshot cli.png --settings cli     # 设置页：general | cli | about

tools/package.sh                             # 打发布包：build/ 下的 .dmg 和 .zip
docs/src/render.sh                           # 重新生成 README 全部配图（需要 Google Chrome）

swift tools/make-icon.swift R1 icon.png      # 画 App 图标
tools/set-icon.sh R1                         # 换图标并重新构建
```

### 说明

- 只依赖系统框架（AppKit、SwiftUI、ServiceManagement、Carbon），没有第三方依赖。
- 所有视图状态都放在 `@Observable` 模型里，所以只装 Command Line Tools（没有 SwiftUI 宏插件）也能编译。
- Bundle ID 是 `local.hawk.agent-launcher`。如果要自己分发修改版，建议改成你自己的，避免和原版的权限、设置混在一起。

## 致谢

- 像素 mascot 来自 [wxtsky/CodeIsland](https://github.com/wxtsky/CodeIsland)，MIT 许可，原许可证见 [`mascots/LICENSE-CodeIsland.txt`](mascots/LICENSE-CodeIsland.txt)。
- [Ghostty](https://ghostty.org) 提供了好用的 AppleScript 接口。

## 许可证

[MIT](LICENSE) © 2026 Hawkawk
