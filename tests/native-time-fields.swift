import Cocoa

final class MemoryPreferences: UserDefaults, @unchecked Sendable {
    var saved: [String: Data] = [:]
    override func data(forKey key: String) -> Data? { saved[key] }
    override func set(_ value: Any?, forKey key: String) { saved[key] = value as? Data }
}

@main
enum NativeTimeFieldChecks {
    static func main() {
        setbuf(stdout, nil)
        let app = NSApplication.shared
        let script = URL(fileURLWithPath: CommandLine.arguments[1])
        let output = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        try! FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let now =
            Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 26, hour: 11))!.timeIntervalSince1970
            * 1000
        let preferences = MemoryPreferences()
        preferences.saved["xiuxian.v1"] = try! JSONSerialization.data(withJSONObject: [
            "config": NapSettings().dictionary, "enabled": true,
            "records": [["at": now - 120000, "seconds": 20, "completed": true]],
        ])
        let delegate = AppDelegate(scriptURL: script, preferences: preferences, testing: true, clock: { now })
        app.delegate = delegate
        Timer.scheduledTimer(withTimeInterval: 35, repeats: false) { _ in
            print("FAIL: time-input test timed out")
            exit(1)
        }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: false) { _ in
            let countdown = delegate.store.seconds
            let stages: [(NSSize, Bool, String, String, String)] = [
                (NSSize(width: 1120, height: 860), false, "10:30", "18:45", "native-time-settings"),
                (NSSize(width: 600, height: 520), false, "10:45", "17:30", "native-time-compact"),
                (NSSize(width: 600, height: 520), true, "10:20", "19:15", "native-time-popover"),
            ]
            func check(_ index: Int) {
                guard index < stages.count else {
                    let restored = try! TimerStore(scriptURL: script, preferences: preferences, clock: { now })
                    require(
                        restored.settings.start == "10:20" && restored.settings.end == "19:15",
                        "Edited times were not saved for relaunch")
                    require(
                        restored.records.count == 1 && restored.records[0].seconds == 20
                            && restored.records[0].completed, "Existing rest record was lost")
                    require(restored.isActive, "Saved schedule did not become active at 11:00")
                    let outside = try! TimerStore(
                        scriptURL: script, preferences: preferences, clock: { now + 9 * 3_600_000 })
                    require(!outside.isActive, "Saved schedule remains active after 19:15")
                    print(
                        "PASS: actual start/end keyboard input in wide, compact and popover layouts survives timer ticks, saves for relaunch and retains existing records"
                    )
                    exit(0)
                }
                let (size, popup, start, end, captureName) = stages[index]
                delegate.window.setFrame(NSRect(origin: delegate.window.frame.origin, size: size), display: true)
                delegate.store.page = .history
                delegate.showWindow()
                Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in
                    delegate.store.page = popup ? .reminder : .settings
                    Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                        func editPair(_ window: NSWindow) {
                            edit(window, index: 0, time: start, store: delegate.store) {
                                require(
                                    delegate.store.settings.start == start,
                                    "Start time did not save in \(captureName): \(delegate.store.settings.start)")
                                edit(window, index: 1, time: end, store: delegate.store) {
                                    require(
                                        delegate.store.settings.end == end,
                                        "End time did not save in \(captureName): \(delegate.store.settings.end)")
                                    require(
                                        delegate.store.seconds == countdown,
                                        "Editing an active schedule reset the work countdown")
                                    capture(window, to: output.appendingPathComponent(captureName + ".png"))
                                    print("PASS: \(captureName) saves \(start)–\(end) from mouse and keyboard input")
                                    if popup { window.close() }
                                    check(index + 1)
                                }
                            }
                        }
                        if popup {
                            click(delegate.window, at: NSPoint(x: size.width - 110, y: 36))
                            Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { _ in
                                guard
                                    let window = NSApp.windows.first(where: {
                                        $0.isVisible && $0.className.contains("Popover")
                                    })
                                else {
                                    print("FAIL: time-settings popover did not open")
                                    exit(1)
                                }
                                editPair(window)
                            }
                        } else {
                            editPair(delegate.window)
                        }
                    }
                }
            }
            check(0)
        }
        app.run()
    }
    static func edit(_ window: NSWindow, index: Int, time: String, store: TimerStore, completion: @escaping () -> Void)
    {
        let fields = timeFields(window)
        require(fields.count == 2, "Expected two visible native time fields")
        let field = fields[index].convert(fields[index].bounds, to: nil)
        // Exercise the outlined input's padding, rather than its native text region.
        click(window, at: NSPoint(x: field.minX - 3, y: field.midY))
        let digits = Array(time.replacingOccurrences(of: ":", with: ""))
        Timer.scheduledTimer(withTimeInterval: 1.1, repeats: false) { _ in
            key(window, String(digits[0]))
            store.tick()
            Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in
                key(window, String(digits[1]))
                key(window, "\u{f703}", code: 124)
                key(window, String(digits[2]))
                Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in
                    key(window, String(digits[3]))
                    key(window, "\r", code: 36)
                    window.makeFirstResponder(window.contentView)
                    Timer.scheduledTimer(withTimeInterval: 0.2, repeats: false) { _ in completion() }
                }
            }
        }
    }
    static func require(_ condition: Bool, _ message: String) {
        if !condition {
            print("FAIL:", message)
            exit(1)
        }
    }
    static func timeFields(_ window: NSWindow) -> [NSDatePicker] {
        descendants(window.contentView!).compactMap { $0 as? NSDatePicker }.filter {
            $0.window === window && !$0.isHiddenOrHasHiddenAncestor && $0.visibleRect.width > 1
                && $0.visibleRect.height > 1
        }.sorted { $0.convert($0.bounds, to: nil).midX < $1.convert($1.bounds, to: nil).midX }
    }
    static func descendants(_ view: NSView) -> [NSView] { [view] + view.subviews.flatMap(descendants) }
    static func click(_ window: NSWindow, at point: NSPoint) {
        let down = NSEvent.mouseEvent(
            with: .leftMouseDown, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        let up = NSEvent.mouseEvent(
            with: .leftMouseUp, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 0)!
        // Native cells can track the mouse inside mouseDown, so queue mouseUp first.
        NSApp.postEvent(up, atStart: false)
        window.sendEvent(down)
    }
    static func key(_ window: NSWindow, _ characters: String, code: UInt16? = nil) {
        let digits: [String: UInt16] = [
            "0": 29, "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26, "8": 28, "9": 25,
        ]
        window.sendEvent(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: characters,
                charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code ?? digits[characters] ?? 0)!)
    }
    static func capture(_ window: NSWindow, to path: URL) {
        guard let view = window.contentView?.superview,
            let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds)
        else {
            print("FAIL: time-settings capture failed")
            exit(1)
        }
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try! bitmap.representation(using: .png, properties: [:])!.write(to: path)
    }
}
