#!/bin/zsh
# 编译 Swift 版并安装到 ~/Applications/Agent Launcher.app
set -e
cd "${0:A:h}"

swift build -c release

# 放在 .noindex 文件夹里，Spotlight / 启动台就不会把这份构建副本当成第二个 App
APP="build/app.noindex/Agent Launcher.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/AgentLauncher "$APP/Contents/MacOS/AgentLauncher"
cp Info.plist "$APP/Contents/Info.plist"
cp icon.icns "$APP/Contents/Resources/AppIcon.icns"
cp mascots/*.gif "$APP/Contents/Resources/"
cp mascots/LICENSE-CodeIsland.txt "$APP/Contents/Resources/"
codesign --force -s - "$APP"
rm -rf "build/Agent Launcher.app"

mkdir -p "$HOME/Applications"
DEST="$HOME/Applications/Agent Launcher.app"
# 正在运行就先退出，替换后重新打开
pkill -x AgentLauncher 2>/dev/null || true
rm -rf "$DEST"
cp -R "$APP" "$DEST"
touch "$DEST"
echo "installed: $DEST"
