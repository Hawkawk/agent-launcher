#!/bin/zsh
# 换 App 图标并重新安装：tools/set-icon.sh R1|R2|R3|E
set -e
cd "${0:A:h}/.."
V=${1:-R1}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
swift tools/make-icon.swift $V $TMP/icon.png
mkdir $TMP/icon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s $TMP/icon.png --out $TMP/icon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s*2)) $((s*2)) $TMP/icon.png --out $TMP/icon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns $TMP/icon.iconset -o icon.icns
./build.sh
open "$HOME/Applications/Agent Launcher.app"
