import Foundation
import JavaScriptCore
import SwiftUI

struct NapSettings: Codable, Equatable {
    var interval = 20
    var duration = 20
    var start = "09:00"
    var end = "18:00"
    var days = [1, 2, 3, 4, 5]
    var sound = true

    var dictionary: [String: Any] {
        ["interval": interval, "duration": duration, "start": start, "end": end, "days": days, "sound": sound]
    }
}

struct RestRecord: Codable, Identifiable {
    let at: Double
    let seconds: Int
    let completed: Bool
    var id: Double { at }
    var date: Date { Date(timeIntervalSince1970: at / 1000) }
}

enum NapPage: String, CaseIterable, Identifiable {
    case reminder, history, settings
    var id: Self { self }
    var title: String {
        switch self {
        case .reminder: return "休息提醒"
        case .history: return "休息记录"
        case .settings: return "设置"
        }
    }
    var symbol: String {
        switch self {
        case .reminder: return "timer"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape"
        }
    }
}

final class TimerStore: ObservableObject {
    @Published private(set) var settings = NapSettings()
    @Published private(set) var records: [RestRecord] = []
    @Published private(set) var enabled = true
    @Published private(set) var phase = "work"
    @Published private(set) var seconds = 1200
    @Published private(set) var isActive = false
    @Published private(set) var closing = false
    @Published private(set) var nextDate: Date?
    @Published private(set) var progress = 0.0
    @Published var page: NapPage? = .reminder
    @Published var showingRest = false
    @Published var notificationStatus = "default"
    @Published var errorMessage: String?
    var onRestStarted: ((Bool) -> Void)?
    var onRestCompleted: (() -> Void)?
    var requestNotifications: (() -> Void)?
    var minimizeToMenuBar: (() -> Void)?
    private let context: JSContext
    private let engine: JSValue
    private let preferences: UserDefaults?
    private let clock: () -> Double
    static let savedKey = "xiuxian.v1"

    init(
        scriptURL: URL, preferences: UserDefaults? = .standard,
        clock: @escaping () -> Double = { Date().timeIntervalSince1970 * 1000 }
    ) throws {
        self.preferences = preferences
        self.clock = clock
        guard let context = JSContext() else {
            throw NSError(domain: "nap", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法初始化计时服务。"])
        }
        self.context = context
        context.evaluateScript(try String(contentsOf: scriptURL, encoding: .utf8))
        let saved =
            preferences?.data(forKey: Self.savedKey).flatMap {
                try? JSONSerialization.jsonObject(with: $0) as? [String: Any]
            } ?? [:]
        context.setObject(saved, forKeyedSubscript: "initialState" as NSString)
        context.setObject(clock(), forKeyedSubscript: "initialTime" as NSString)
        guard let engine = context.evaluateScript("new RestTimer.TimerEngine(initialState, initialTime)"),
            !engine.isUndefined, !engine.isNull, context.exception == nil
        else {
            throw NSError(domain: "nap", code: 2, userInfo: [NSLocalizedDescriptionKey: "无法加载计时逻辑。"])
        }
        self.engine = engine
        context.exceptionHandler = { [weak self] _, exception in
            self?.errorMessage = "计时服务发生错误：\(exception?.toString() ?? "未知错误")"
        }
        refresh(includeSnapshot: true)
    }

    var isResting: Bool { phase == "rest" }
    var status: String { isResting ? "正在休息" : !enabled ? "提醒已暂停" : isActive ? "提醒已开启" : "等待生效时段" }
    var countdown: String { Self.format(seconds) }
    static func format(_ seconds: Int) -> String {
        String(format: "%02d:%02d", max(0, seconds) / 60, max(0, seconds) % 60)
    }
    var countdownLabel: String {
        isResting ? "休息时间" : !enabled ? "已暂停" : !isActive ? "等待下个生效时段" : closing ? "本时段剩余" : "距离下一次休息"
    }
    var scheduleDescription: String {
        let days = settings.days
        let label =
            days.isEmpty
            ? "未选择日期"
            : days.count == 7
                ? "每天"
                : Set(days) == Set([1, 2, 3, 4, 5])
                    ? "工作日"
                    : "周"
                        + [1, 2, 3, 4, 5, 6, 0].filter { days.contains($0) }.map {
                            ["日", "一", "二", "三", "四", "五", "六"][$0]
                        }.joined(separator: "、")
        return days.isEmpty ? label : "\(label)  \(settings.start)–\(settings.end)"
    }
    var nextDescription: String {
        guard enabled else { return "继续提醒后恢复本轮计时" }
        guard let nextDate else { return settings.days.isEmpty ? "在设置中选择每周提醒日期" : "休息结束后开始下一轮" }
        let format = DateFormatter()
        format.locale = Locale(identifier: "zh_CN")
        format.dateFormat = isActive ? "HH:mm" : "M 月 d 日 HH:mm"
        return format.string(from: nextDate) + (closing ? " 结束本时段提醒" : isActive ? " 提醒休息" : " 开始提醒")
    }
    var todayRecords: [RestRecord] {
        records.filter { Calendar.current.isDate($0.date, inSameDayAs: Date(timeIntervalSince1970: clock() / 1000)) }
    }
    var completedToday: Int { todayRecords.filter(\.completed).count }
    var restSecondsToday: Int { todayRecords.reduce(0) { $0 + $1.seconds } }
    var streak: Int {
        let calendar = Calendar.current
        let dates = Set(records.filter(\.completed).map { calendar.startOfDay(for: $0.date) })
        var date = calendar.startOfDay(for: Date(timeIntervalSince1970: clock() / 1000))
        var count = 0
        if !dates.contains(date) { date = calendar.date(byAdding: .day, value: -1, to: date)! }
        while dates.contains(date) {
            count += 1
            date = calendar.date(byAdding: .day, value: -1, to: date)!
        }
        return count
    }

    func binding<T>(_ keyPath: WritableKeyPath<NapSettings, T>) -> Binding<T> {
        Binding(
            get: { self.settings[keyPath: keyPath] },
            set: { value in
                var settings = self.settings
                settings[keyPath: keyPath] = value
                self.update(settings)
            })
    }
    func update(_ value: NapSettings) {
        guard (1...180).contains(value.interval), (5...600).contains(value.duration) else {
            errorMessage = "提醒间隔为 1–180 分钟，休息时长为 5–600 秒。"
            return
        }
        engine.invokeMethod("update", withArguments: [value.dictionary, clock()])
        refresh(includeSnapshot: true)
        persist()
        tick()
    }
    func toggleDay(_ day: Int) {
        var value = settings
        if value.days.contains(day) { value.days.removeAll { $0 == day } } else { value.days.append(day) }
        update(value)
    }
    func setWeekdays() {
        var value = settings
        value.days = [1, 2, 3, 4, 5]
        update(value)
    }
    func tick() {
        let event = engine.invokeMethod("tick", withArguments: [clock()])?.toString()
        refresh(includeSnapshot: event == "completed")
        if event == "rest" {
            showingRest = true
            onRestStarted?(true)
        }
        if event == "completed" {
            showingRest = false
            persist()
            onRestCompleted?()
        }
    }
    func toggle() {
        guard !isResting else { return }
        engine.invokeMethod("toggle", withArguments: [clock()])
        refresh()
        persist()
    }
    func rest() {
        guard !isResting else {
            showingRest = true
            return
        }
        engine.invokeMethod("startRest", withArguments: [clock()])
        refresh()
        showingRest = true
        onRestStarted?(false)
    }
    func finish() {
        guard isResting else { return }
        engine.invokeMethod("finish", withArguments: [clock()])
        refresh(includeSnapshot: true)
        showingRest = false
        persist()
    }
    func snooze() {
        guard isResting else { return }
        engine.invokeMethod("snooze", withArguments: [clock()])
        refresh()
        showingRest = false
    }
    private func persist() {
        guard let preferences, let snapshot = engine.invokeMethod("snapshot", withArguments: [])?.toDictionary() else {
            return
        }
        do { preferences.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: Self.savedKey) } catch {
            errorMessage = "设置无法保存，请检查设备存储空间。"
        }
    }
    private func refresh(includeSnapshot: Bool = false) {
        let now = clock()
        if includeSnapshot, let snapshot = engine.invokeMethod("snapshot", withArguments: [])?.toDictionary() {
            if let raw = snapshot["config"], let data = try? JSONSerialization.data(withJSONObject: raw),
                let value = try? JSONDecoder().decode(NapSettings.self, from: data), settings != value
            {
                settings = value
            }
            if let raw = snapshot["records"], let data = try? JSONSerialization.data(withJSONObject: raw),
                let value = try? JSONDecoder().decode([RestRecord].self, from: data)
            {
                records = value
            }
        }
        enabled = engine.forProperty("enabled").toBool()
        phase = engine.forProperty("phase").toString() ?? "work"
        let remaining = Int(engine.invokeMethod("seconds", withArguments: [now])?.toInt32() ?? 0)
        let window = engine.invokeMethod("active", withArguments: [now])?.toDictionary()
        isActive = window != nil
        let deadline = engine.forProperty("deadline")
        let end = (window?["end"] as? NSNumber)?.doubleValue
        closing = !isResting && enabled && isActive && !deadline!.isNull && deadline!.toDouble() >= (end ?? .infinity)
        seconds = closing ? max(0, Int(ceil(((end ?? now) - now) / 1000))) : remaining
        let duration = isResting ? engine.forProperty("restDuration").toDouble() : Double(settings.interval * 60)
        progress = max(0, min(1, 1 - Double(seconds) / max(1, duration)))
        if isResting || !enabled {
            nextDate = nil
        } else if closing, let end {
            nextDate = Date(timeIntervalSince1970: end / 1000)
        } else if isActive, let deadline, !deadline.isNull {
            nextDate = Date(timeIntervalSince1970: deadline.toDouble() / 1000)
        } else {
            let next = context.objectForKeyedSubscript("RestTimer").invokeMethod(
                "nextWindow", withArguments: [now, settings.dictionary])
            nextDate = next?.isNull == false ? Date(timeIntervalSince1970: next!.toDouble() / 1000) : nil
        }
    }
}
