#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/module-cache
native_sources=(macos/TimerStore.swift macos/Theme.swift macos/NativeTimePicker.swift macos/Views/*.swift macos/AppDelegate.swift)
native_frameworks=(-framework Cocoa -framework CoreText -framework SwiftUI -framework JavaScriptCore -framework UserNotifications)
swiftc -O -parse-as-library -module-cache-path build/module-cache -framework SwiftUI -framework JavaScriptCore macos/TimerStore.swift tests/native-store.swift -o build/native-store-check
build/native-store-check "$PWD/web/timer.js"
swiftc -O -parse-as-library -module-cache-path build/module-cache "${native_frameworks[@]}" "${native_sources[@]}" tests/native-time-fields.swift -o build/native-time-fields-check
build/native-time-fields-check "$PWD/web/timer.js" "$PWD/previews"
swiftc -O -parse-as-library -module-cache-path build/module-cache "${native_frameworks[@]}" "${native_sources[@]}" tests/native-app.swift -o build/native-app-check
build/native-app-check "$PWD/web/timer.js" "$PWD/previews"
