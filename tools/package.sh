#!/bin/zsh
# 打发布包：build/Agent-Launcher-<版本>-arm64.dmg 和 .zip
#   先跑 ./build.sh，再跑 tools/package.sh
set -e
cd "${0:A:h}/.."
# 放在 .noindex 文件夹里，Spotlight / 启动台就不会把这份构建副本当成第二个 App
APP="build/app.noindex/Agent Launcher.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
ARCH=$(lipo -archs "$APP/Contents/MacOS/AgentLauncher" | tr ' ' '-')
NAME="Agent-Launcher-$VERSION-$ARCH"
codesign --verify --deep --strict "$APP"

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
ditto --norsrc --noextattr --noqtn "$APP" "$STAGE/Agent Launcher.app"
codesign --verify --deep --strict "$STAGE/Agent Launcher.app"

# zip：不带扩展属性和资源分支，否则用 unzip 解压后签名会失效
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$STAGE/Agent Launcher.app" "$STAGE/$NAME.zip"

# dmg：App + 指向「应用程序」的快捷方式，打开后拖进去即可
DMG_STAGE="$STAGE/dmg"
mkdir -p "$DMG_STAGE"
ditto --norsrc --noextattr --noqtn "$STAGE/Agent Launcher.app" "$DMG_STAGE/Agent Launcher.app"
ln -s /Applications "$DMG_STAGE/Applications"
hdiutil create -quiet -volname "Agent Launcher $VERSION" -srcfolder "$DMG_STAGE" -fs HFS+ -format UDZO "$STAGE/$NAME.dmg"

mv -f "$STAGE/$NAME.zip" "build/$NAME.zip"
mv -f "$STAGE/$NAME.dmg" "build/$NAME.dmg"

ls -lh "build/$NAME".{dmg,zip}
