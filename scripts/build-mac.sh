#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [ "$(uname)" != "Darwin" ]; then
  echo "请在 macOS 上运行此构建脚本。" >&2
  exit 1
fi
app_path="dist/休息一下.app"
host_arch="$(uname -m)"
case "$host_arch" in
  arm64) archive_arch="AppleSilicon" ;;
  x86_64) archive_arch="Intel" ;;
  *) echo "不支持的构建架构：$host_arch" >&2; exit 1 ;;
esac
native_sources=(macos/TimerStore.swift macos/Theme.swift macos/NativeTimePicker.swift macos/Views/*.swift macos/AppDelegate.swift)
mkdir -p build/module-cache dist
staging_path="$(mktemp -d "$PWD/build/nap.XXXXXX")"
new_app="$staging_path/休息一下.app"
mkdir -p "$new_app/Contents/MacOS" "$new_app/Contents/Resources"
swiftc -O -target "$host_arch-apple-macos13.0" -module-cache-path build/module-cache -framework Cocoa -framework CoreText -framework SwiftUI -framework JavaScriptCore -framework UserNotifications macos/main.swift "${native_sources[@]}" -o "$new_app/Contents/MacOS/nap"
cp macos/Info.plist "$new_app/Contents/Info.plist"
cp macos/AppIcon.icns "$new_app/Contents/Resources/AppIcon.icns"
cp web/timer.js "$new_app/Contents/Resources/timer.js"
cp -R macos/fonts "$new_app/Contents/Resources/fonts"
codesign --force --deep --sign - "$new_app"
codesign --verify --deep --strict "$new_app"
if [ -d "$app_path" ]; then mv "$app_path" "$staging_path/previous.app"; fi
if [ -d "dist/休闲一下.app" ]; then mv "dist/休闲一下.app" "$staging_path/legacy.app"; fi
if [ -f "dist/休闲一下-macOS-AppleSilicon.zip" ]; then mv "dist/休闲一下-macOS-AppleSilicon.zip" "$staging_path/legacy.zip"; fi
mv "$new_app" "$app_path"
ditto -c -k --sequesterRsrc --keepParent "$app_path" "dist/nap-macOS-$archive_arch.zip"
cp "dist/nap-macOS-$archive_arch.zip" "dist/休息一下-macOS-$archive_arch.zip"
echo "已构建：$PWD/$app_path"
