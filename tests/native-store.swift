import Foundation

@main
enum NativeStoreChecks {
    static func main() throws {
        let calendar = Calendar.current
        let start =
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 23, hour: 10))!.timeIntervalSince1970 * 1000
        var now = start
        let store = try TimerStore(
            scriptURL: URL(fileURLWithPath: CommandLine.arguments[1]), preferences: nil, clock: { now })
        for _ in 0..<5 {
            now += 60000
            store.tick()
        }
        precondition(store.seconds == 900)
        store.binding(\.duration).wrappedValue = 60
        precondition(store.seconds == 900, "Rest-duration binding restarted work")
        store.binding(\.interval).wrappedValue = 30
        precondition(store.seconds == 1500, "Interval binding lost five minutes of work")
        precondition(store.nextDate == Date(timeIntervalSince1970: (start + 30 * 60000) / 1000))
        store.toggle()
        now += 10000
        store.tick()
        precondition(store.seconds == 1500)
        store.binding(\.interval).wrappedValue = 45
        precondition(store.seconds == 2400)
        store.toggle()
        now += 1000
        store.tick()
        precondition(store.seconds == 2399)
        store.rest()
        precondition(store.seconds == 60)
        store.binding(\.duration).wrappedValue = 20
        precondition(store.seconds == 60, "Current rest was reset by duration change")
        now += 60000
        store.tick()
        precondition(store.completedToday == 1 && store.restSecondsToday == 60)
        precondition(store.seconds == 2700)
        store.rest()
        precondition(store.seconds == 20)
        store.snooze()
        now += 1000
        store.tick()
        store.binding(\.duration).wrappedValue = 30
        precondition(store.seconds == 299, "Snooze was reset by duration change")
        let outside = try TimerStore(
            scriptURL: URL(fileURLWithPath: CommandLine.arguments[1]), preferences: nil,
            clock: { start + 10 * 3_600_000 })
        precondition(!outside.isActive && outside.errorMessage == nil)
        print(
            "PASS: native SwiftUI bindings preserve elapsed work, pause, current rest, snooze and completed records through the shared JavaScriptCore engine."
        )
    }
}
