#!/bin/zsh
# 打发布包：build/Agent-Launcher-<版本>-arm64.dmg 和 .zip
#   先跑 ./build.sh，再跑 tools/package.sh
set -e
cd "${0:A:h}/.."
# 放在 .noindex 文件夹里，Spotlight / 启动台就不会把这份构建副本当成第二个 App
APP="build/app.noindex/Agent Launcher.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
NAME="Agent-Launcher-$VERSION-arm64"
codesign --verify --deep --strict "$APP"

# zip：不带扩展属性和资源分支，否则用 unzip 解压后签名会失效
rm -f "build/$NAME.zip"
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$APP" "build/$NAME.zip"

# dmg：App + 指向「应用程序」的快捷方式，打开后拖进去即可
STAGE=$(mktemp -d)
ditto --norsrc --noextattr --noqtn "$APP" "$STAGE/Agent Launcher.app"
ln -s /Applications "$STAGE/Applications"
rm -f "build/$NAME.dmg"
hdiutil create -quiet -volname "Agent Launcher $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO "build/$NAME.dmg"
rm -rf "$STAGE"

ls -lh "build/$NAME".{dmg,zip}
