import Cocoa

@main
enum NativeAppChecks {
    static func main() {
        setbuf(stdout, nil)
        let app = NSApplication.shared
        var now = Date().timeIntervalSince1970 * 1000
        let script = URL(fileURLWithPath: CommandLine.arguments[1])
        let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        try! FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        NSApp.applicationIconImage = NSImage(
            contentsOf: script.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent(
                "macos/AppIcon.icns"))
        let delegate = AppDelegate(scriptURL: script, preferences: nil, testing: true, clock: { now })
        app.delegate = delegate
        Timer.scheduledTimer(withTimeInterval: 45, repeats: false) { _ in
            print("FAIL: native app timed out")
            exit(1)
        }
        Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { _ in
            let store = delegate.store!
            var settings = store.settings
            settings.start = "00:00"
            settings.end = "00:00"
            settings.days = Array(0...6)
            store.update(settings)
            let before = store.seconds
            delegate.window.performMiniaturize(nil)
            precondition(!delegate.window.isVisible, "Yellow minimize button did not hide the window")
            precondition(!delegate.window.isMiniaturized, "App minimized to Dock instead of menu bar")
            precondition(NSApp.activationPolicy() == .accessory, "Dock icon remained after minimizing")
            precondition(delegate.statusItem.menu != nil)
            precondition(
                delegate.window.toolbar != nil
                    && NSImage(systemSymbolName: "arrow.up.right.square", accessibilityDescription: nil) != nil,
                "Native toolbar or minimize symbol is missing")
            now += 3000
            Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { _ in
                precondition(store.seconds == before - 3, "Menu-bar timer stopped while window was hidden")
                delegate.showWindow()
                precondition(delegate.window.isVisible && NSApp.activationPolicy() == .regular)
                delegate.window.performClose(nil)
                precondition(
                    !delegate.window.isVisible && NSApp.activationPolicy() == .accessory,
                    "Close button failed to tuck away")
                delegate.showWindow()
                Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
                    capture(delegate.window, to: output.appendingPathComponent("native.png"))
                    store.page = .settings
                    Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                        capture(delegate.window, to: output.appendingPathComponent("native-settings.png"))
                        store.page = .reminder
                        store.rest()
                        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
                            precondition(delegate.window.attachedSheet != nil, "Native rest sheet was not presented")
                            capture(
                                delegate.window.attachedSheet!, to: output.appendingPathComponent("native-rest.png"))
                            store.binding(\.sound).wrappedValue = false
                            Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                                capture(
                                    delegate.window.attachedSheet!,
                                    to: output.appendingPathComponent("native-rest-muted.png"))
                                store.snooze()
                                resizeChecks(delegate, output: output) {
                                    print(
                                        "PASS: native menu-bar behavior, background timer, rest sheets and responsive window layouts. Captured native views."
                                    )
                                    exit(0)
                                }
                            }
                        }
                    }
                }
            }
        }
        app.run()
    }
    static func resizeChecks(_ delegate: AppDelegate, output: URL, completion: @escaping () -> Void) {
        let sizes: [(CGFloat, CGFloat)] = [(1120, 860), (900, 640), (720, 720), (600, 520), (1120, 520), (1440, 920)]
        let countdown = delegate.store.seconds
        func check(_ index: Int) {
            guard index < sizes.count else {
                delegate.window.setFrame(
                    NSRect(origin: delegate.window.frame.origin, size: NSSize(width: 600, height: 520)), display: true)
                delegate.store.page = .reminder
                Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                    click(delegate.window, at: NSPoint(x: delegate.window.frame.width - 110, y: 36))
                    Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                        guard
                            let popover = NSApp.windows.first(where: {
                                $0.isVisible && $0.className.contains("Popover")
                            })
                        else { fatalError("Small-window rhythm popover did not open") }
                        precondition(
                            delegate.store.seconds == countdown, "Opening compact settings reset the countdown")
                        capture(popover, to: output.appendingPathComponent("native-rhythm-popover.png"))
                        popover.close()
                        delegate.store.rest()
                        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
                            guard let sheet = delegate.window.attachedSheet else {
                                fatalError("Small-window rest sheet is missing")
                            }
                            precondition(
                                sheet.frame.width <= delegate.window.frame.width
                                    && sheet.frame.height <= delegate.window.frame.height,
                                "Rest sheet exceeds the small window")
                            capture(sheet, to: output.appendingPathComponent("native-rest-compact.png"))
                            delegate.store.snooze()
                            completion()
                        }
                    }
                }
                return
            }
            let (width, height) = sizes[index]
            delegate.store.page = .reminder
            delegate.window.setFrame(
                NSRect(origin: delegate.window.frame.origin, size: NSSize(width: width, height: height)), display: true)
            Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                precondition(delegate.store.seconds == countdown, "Resizing reset the running countdown")
                print(
                    "PASS: resizing to \(Int(width))x\(Int(height)) preserves countdown; captured for visual inspection"
                )
                capture(delegate.window, to: output.appendingPathComponent("native-\(Int(width))x\(Int(height)).png"))
                delegate.store.page = .settings
                Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { _ in
                    capture(
                        delegate.window,
                        to: output.appendingPathComponent("native-settings-\(Int(width))x\(Int(height)).png"))
                    check(index + 1)
                }
            }
        }
        check(0)
    }
    static func click(_ window: NSWindow, at point: NSPoint) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            window.sendEvent(event)
        }
    }
    static func capture(_ window: NSWindow, to path: URL) {
        guard let view = window.contentView?.superview,
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
        else { fatalError("Capture failed") }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        guard let data = bitmap.representation(using: .png, properties: [:]) else { fatalError("PNG failed") }
        try! data.write(to: path)
    }
}
