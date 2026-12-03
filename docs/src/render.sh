#!/bin/zsh
# 重新生成 README 配图（docs/images/*.png）
#   1. 先装好最新的 App（./build.sh），用它离屏渲染界面到 docs/src/raw/
#   2. 再用无头 Chrome 把 scenes.html 里的各个场景截成 2 倍图
set -e
cd "${0:A:h}"
APP_BIN="$HOME/Applications/Agent Launcher.app/Contents/MacOS/AgentLauncher"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
OUT=../images
PROFILE=$(mktemp -d)

"$APP_BIN" --snapshot raw/raw-panel.png
"$APP_BIN" --snapshot raw/raw-tray.png --compact
for t in general cli about; do "$APP_BIN" --snapshot raw/raw-settings-$t.png --settings $t; done

shoot() {  # 场景名 宽 高
  "$CHROME" --headless=new --hide-scrollbars --force-device-scale-factor=2 \
    --window-size=$2,$3 --virtual-time-budget=2000 --user-data-dir="$PROFILE" \
    --screenshot="$PWD/$OUT/$1.png" "file://$PWD/scenes.html#$1" 2>/dev/null
}
shoot hero 1280 640
shoot tray 760 450
shoot dock 760 560
shoot settings-general 680 760
shoot settings-cli 920 800
shoot settings-about 680 540
rm -rf "$PROFILE"
echo "done: $(ls $OUT)"
