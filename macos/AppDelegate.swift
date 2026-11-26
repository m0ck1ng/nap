import Cocoa
import CoreText
import SwiftUI
import UserNotifications

final class NapWindow: NSWindow {
    var onMinimize: (() -> Void)?
    override func miniaturize(_ sender: Any?) { onMinimize?() }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, UNUserNotificationCenterDelegate {
    private(set) var window: NapWindow!
    private(set) var store: TimerStore!
    private(set) var statusItem: NSStatusItem!
    private var statusLabel: NSMenuItem!
    private var pauseItem: NSMenuItem!
    private var timer: Timer?
    private var activity: NSObjectProtocol?
    private let scriptURL: URL?
    private let preferences: UserDefaults?
    private let testing: Bool
    private let clock: () -> Double

    init(
        scriptURL: URL? = nil, preferences: UserDefaults? = .standard, testing: Bool = false,
        clock: @escaping () -> Double = { Date().timeIntervalSince1970 * 1000 }
    ) {
        self.scriptURL = scriptURL
        self.preferences = preferences
        self.testing = testing
        self.clock = clock
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        do {
            guard let url = scriptURL ?? Bundle.main.url(forResource: "timer", withExtension: "js") else {
                throw NSError(domain: "nap", code: 3, userInfo: [NSLocalizedDescriptionKey: "计时文件缺失，请重新构建应用。"])
            }
            store = try TimerStore(scriptURL: url, preferences: preferences, clock: clock)
        } catch {
            let alert = NSAlert()
            alert.messageText = "无法打开休息一下"
            alert.informativeText = error.localizedDescription
            if testing {
                print(error.localizedDescription)
                exit(1)
            }
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        store.onRestStarted = { [weak self] automatic in
            guard let self else { return }
            self.showWindow()
            self.chime()
            if automatic { self.notify() }
        }
        store.onRestCompleted = { [weak self] in self?.chime() }
        store.requestNotifications = { [weak self] in self?.requestNotifications() }
        store.minimizeToMenuBar = { [weak self] in self?.hideToMenuBar() }
        let iconURL =
            Bundle.main.url(forResource: "AppIcon", withExtension: "icns")
            ?? scriptURL?.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent(
                "macos/AppIcon.icns")
        if let iconURL, let icon = NSImage(contentsOf: iconURL) { NSApp.applicationIconImage = icon }
        for name in ["Nunito", "Literata"] {
            let fontURL =
                Bundle.main.url(forResource: name, withExtension: "ttf", subdirectory: "fonts")
                ?? scriptURL?.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent(
                    "macos/fonts/\(name).ttf")
            if let fontURL { CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil) }
        }

        window = NapWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1120, height: 860),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered,
            defer: false)
        window.title = "休息一下 · nap"
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 600, height: 520)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.onMinimize = { [weak self] in self?.hideToMenuBar() }
        window.contentView = NSHostingView(
            rootView: NapRootView(store: store).environment(\.locale, Locale(identifier: "zh_CN")))
        window.backgroundColor = NSColor(red: 1, green: 253.0 / 255, blue: 247.0 / 255, alpha: 1)
        window.appearance = NSAppearance(named: .aqua)
        window.titlebarAppearsTransparent = true
        window.toolbarStyle = .unified
        if !testing { window.setFrameAutosaveName("NapPaperWindow") }
        window.center()
        configureMenus()
        configureStatusItem()
        if !testing {
            UNUserNotificationCenter.current().delegate = self
            notificationStatus()
            activity = ProcessInfo.processInfo.beginActivity(
                options: .userInitiatedAllowingIdleSystemSleep, reason: "定时提醒眼睛休息")
        }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.store.tick()
            self?.updateStatus()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        showWindow()
        window.makeFirstResponder(window.contentView)
    }

    private func configureMenus() {
        let main = NSMenu()
        let appRoot = NSMenuItem(title: "nap", action: nil, keyEquivalent: "")
        let appMenu = NSMenu(title: "nap")
        let about = appMenu.addItem(withTitle: "关于休息一下", action: #selector(showAbout), keyEquivalent: "")
        about.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "隐藏休息一下", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "退出休息一下", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appRoot.submenu = appMenu
        main.addItem(appRoot)
        let editRoot = NSMenuItem(title: "编辑", action: nil, keyEquivalent: "")
        let edit = NSMenu(title: "编辑")
        for (title, action, key) in [
            ("撤销", Selector(("undo:")), "z"), ("剪切", #selector(NSText.cut(_:)), "x"),
            ("复制", #selector(NSText.copy(_:)), "c"), ("粘贴", #selector(NSText.paste(_:)), "v"),
            ("全选", #selector(NSText.selectAll(_:)), "a"),
        ] { edit.addItem(withTitle: title, action: action, keyEquivalent: key) }
        editRoot.submenu = edit
        main.addItem(editRoot)
        let windowRoot = NSMenuItem(title: "窗口", action: nil, keyEquivalent: "")
        let windowMenu = NSMenu(title: "窗口")
        let minimize = windowMenu.addItem(withTitle: "收起到菜单栏", action: #selector(hideToMenuBar), keyEquivalent: "m")
        minimize.target = self
        let open = windowMenu.addItem(withTitle: "显示主窗口", action: #selector(showWindow), keyEquivalent: "0")
        open.target = self
        windowRoot.submenu = windowMenu
        main.addItem(windowRoot)
        NSApp.mainMenu = main
        NSApp.windowsMenu = windowMenu
    }
    private func configureStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "timer", accessibilityDescription: "休息一下")
        statusItem.button?.toolTip = "休息一下 · nap"
        let menu = NSMenu()
        menu.autoenablesItems = false
        statusLabel = NSMenuItem(title: "休息一下", action: nil, keyEquivalent: "")
        statusLabel.isEnabled = false
        menu.addItem(statusLabel)
        menu.addItem(.separator())
        let open = menu.addItem(withTitle: "打开休息一下", action: #selector(showWindow), keyEquivalent: "")
        open.target = self
        let rest = menu.addItem(withTitle: "现在休息", action: #selector(startRest), keyEquivalent: "")
        rest.target = self
        pauseItem = menu.addItem(withTitle: "暂停提醒", action: #selector(toggle), keyEquivalent: "")
        pauseItem.target = self
        let settings = menu.addItem(withTitle: "设置…", action: #selector(showSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出休息一下", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        statusItem.menu = menu
        updateStatus()
    }
    private func updateStatus() {
        statusLabel?.title = "\(store.status) · \(store.countdown)"
        pauseItem?.title = store.enabled ? "暂停提醒" : "继续提醒"
        pauseItem?.isEnabled = !store.isResting
        statusItem?.button?.toolTip = "休息一下 · nap\n\(store.status) · \(store.countdown)"
    }
    @objc func hideToMenuBar() {
        window.orderOut(nil)
        NSApp.setActivationPolicy(.accessory)
    }
    @objc func showWindow() {
        NSApp.setActivationPolicy(.regular)
        NSApp.unhide(nil)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    @objc private func startRest() {
        showWindow()
        store.rest()
        updateStatus()
    }
    @objc private func toggle() {
        store.toggle()
        updateStatus()
    }
    @objc private func showSettings() {
        store.page = .settings
        showWindow()
    }
    @objc private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "休息一下 · nap",
            .applicationVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
                ?? "开发版", .credits: NSAttributedString(string: "定时休息，好好看世界。"),
        ])
    }
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        hideToMenuBar()
        return false
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        if !testing { UNUserNotificationCenter.current().removeAllDeliveredNotifications() }
    }
    private func chime() { if !testing && store.settings.sound { NSSound(named: "Glass")?.play() } }
    private func notify() {
        guard !testing else { return }
        let content = UNMutableNotificationContent()
        content.title = "休息一下"
        content.body = "看向远处，让眼睛休息 \(store.settings.duration) 秒。"
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .authorized {
                UNUserNotificationCenter.current().add(
                    UNNotificationRequest(identifier: "xiuxian-rest", content: content, trigger: nil))
            }
        }
    }
    private func notificationStatus() {
        guard !testing else { return }
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.store.notificationStatus =
                    settings.authorizationStatus == .authorized
                    ? "granted" : settings.authorizationStatus == .denied ? "denied" : "default"
            }
        }
    }
    private func requestNotifications() {
        guard !testing else { return }
        if store.notificationStatus == "denied" {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                NSWorkspace.shared.open(url)
            }
        } else {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] _, error in
                if let error { DispatchQueue.main.async { self?.store.errorMessage = error.localizedDescription } }
                self?.notificationStatus()
            }
        }
    }
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) { completionHandler([.banner]) }
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        DispatchQueue.main.async {
            self.showWindow()
            completionHandler()
        }
    }
}
