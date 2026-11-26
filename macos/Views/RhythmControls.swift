import SwiftUI

struct RhythmCard: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var horizontalNumbers = false
    var sideBySide = false
    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 12) {
            HStack {
                Label("我的休息节奏", systemImage: "clock").font(NapTheme.font(16, .black))
                Spacer()
                Label("已保存", systemImage: "checkmark").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
            }
            let formLayout =
                sideBySide
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 20))
                : AnyLayout(VStackLayout(alignment: .leading, spacing: compact ? 10 : 12))
            formLayout {
                VStack(alignment: .leading, spacing: 12) {
                    let numberLayout =
                        horizontalNumbers && !sideBySide
                        ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                        : AnyLayout(VStackLayout(alignment: .leading, spacing: compact ? 10 : 12))
                    numberLayout {
                        NumberSetting(
                            store: store, title: "多久提醒一次？", keyPath: \.interval, range: 1...180, presets: [20, 30, 45],
                            unit: "分钟", tint: NapTheme.yellow)
                        NumberSetting(
                            store: store, title: "每次休息多久？", keyPath: \.duration, range: 5...600, presets: [20, 30, 60],
                            unit: "秒", tint: NapTheme.blueSoft)
                    }
                    if sideBySide {
                        Rectangle().fill(NapTheme.line).frame(height: 1)
                        soundControls
                    }
                }.frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 10) {
                    if !sideBySide { Rectangle().fill(NapTheme.line).frame(height: 1) }
                    ScheduleFields(store: store)
                }.frame(maxWidth: .infinity)
            }
            if !sideBySide {
                Rectangle().fill(NapTheme.line).frame(height: 1)
                soundControls
            }
        }.padding(compact ? 16 : 20).background(
            LinearGradient(colors: [.white, NapTheme.blueSoft.opacity(0.18)], startPoint: .top, endPoint: .bottom)
        ).clipShape(RoundedRectangle(cornerRadius: 22)).sticker()
    }
    private var soundControls: some View {
        VStack(spacing: 10) {
            HStack {
                Label("休息时，叮一声", systemImage: "speaker.wave.2").font(NapTheme.font(12))
                Spacer()
                SoundSwitch(store: store)
            }
            HStack {
                Text("想收到系统通知？").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
                Spacer()
                Button(
                    store.notificationStatus == "granted"
                        ? "通知已开启" : store.notificationStatus == "denied" ? "在系统设置中开启 ↗" : "开启通知 ↗"
                ) { store.requestNotifications?() }.buttonStyle(.plain).font(NapTheme.font(11, .heavy)).underline()
                    .disabled(store.notificationStatus == "granted")
            }
        }
    }
}

struct RhythmPanel: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var horizontalNumbers = false
    var sideBySide = false
    var body: some View {
        // Keep the same editors alive when their content grows or the window resizes.
        ScrollView {
            RhythmCard(store: store, compact: compact, horizontalNumbers: horizontalNumbers, sideBySide: sideBySide)
                .padding(.bottom, 6)
        }
    }
}

struct NumberSetting: View {
    @ObservedObject var store: TimerStore
    @State private var custom = false
    let title: String
    let keyPath: WritableKeyPath<NapSettings, Int>
    let range: ClosedRange<Int>
    let presets: [Int]
    let unit: String
    var tint = NapTheme.yellow
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(NapTheme.font(12, .heavy))
            HStack(spacing: 3) {
                ForEach(presets, id: \.self) { value in
                    segment("\(value) \(unit)", selected: !custom && store.settings[keyPath: keyPath] == value) {
                        custom = false
                        store.binding(keyPath).wrappedValue = value
                    }
                }
                segment("自定义", selected: custom || !presets.contains(store.settings[keyPath: keyPath])) {
                    custom = true
                }
            }.padding(4).sticker(.white, radius: 10, depth: 3, line: 2.5)
            if custom || !presets.contains(store.settings[keyPath: keyPath]) {
                HStack(spacing: 7) {
                    Text("数值").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
                    TextField(title, value: store.binding(keyPath), format: .number.grouping(.never)).textFieldStyle(
                        .roundedBorder
                    ).frame(width: 70).labelsHidden()
                    Text(unit).font(NapTheme.font(11))
                    Spacer()
                    Stepper(title, value: store.binding(keyPath), in: range).labelsHidden().fixedSize()
                }.padding(.top, 3)
            }
        }
    }
    private func segment(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(NapTheme.font(11, .heavy)).frame(maxWidth: .infinity).padding(.vertical, 6).background(
                RoundedRectangle(cornerRadius: 6).fill(selected ? tint : .white).overlay(
                    RoundedRectangle(cornerRadius: 6).strokeBorder(selected ? NapTheme.ink : .clear, lineWidth: 2)))
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct ScheduleFields: View {
    @ObservedObject var store: TimerStore
    @State private var requestedTime: String?
    @State private var focusRequest = 0
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("在哪些时间段提醒？", systemImage: "calendar").font(NapTheme.font(12, .heavy))
            HStack(alignment: .bottom, spacing: 9) {
                timeField("开始时间", keyPath: \.start)
                Text("—").foregroundStyle(NapTheme.muted).padding(.bottom, 9)
                timeField("结束时间", keyPath: \.end)
            }
            Text("可输入时间，也可用右侧箭头调整。").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
            HStack {
                Text("每周重复").font(NapTheme.font(11))
                Spacer()
                Button("选工作日", action: store.setWeekdays).buttonStyle(.plain).font(NapTheme.font(11, .heavy))
                    .underline()
            }
            HStack(spacing: 7) {
                ForEach([1, 2, 3, 4, 5, 6, 0], id: \.self) { day in
                    let selected = store.settings.days.contains(day)
                    Button {
                        store.toggleDay(day)
                    } label: {
                        Text(["日", "一", "二", "三", "四", "五", "六"][day]).font(NapTheme.font(12, .heavy)).foregroundStyle(
                            selected ? .white : NapTheme.ink
                        ).frame(maxWidth: .infinity).frame(height: 32)
                    }
                    .buttonStyle(WeekdayStyle(selected: selected)).accessibilityLabel(
                        "星期\(["日", "一", "二", "三", "四", "五", "六"][day])"
                    ).accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            Text(
                store.settings.days.isEmpty
                    ? "还没选日期，自动提醒会先等一等。"
                    : store.settings.start >= store.settings.end ? "跨夜按开始当天生效；时间相同表示连续 24 小时。" : "其他时间不打扰，安心下班。"
            ).font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
        }
    }
    private func timeField(_ label: String, keyPath: WritableKeyPath<NapSettings, String>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
            NativeTimePicker(
                label: label, selection: timeBinding(keyPath), focusRequest: requestedTime == label ? focusRequest : 0
            )
            .padding(6).frame(maxWidth: .infinity).sticker(NapTheme.paper, radius: 9, depth: 2, line: 2.5)
            .contentShape(Rectangle()).onTapGesture {
                requestedTime = label
                focusRequest += 1
            }
            .help("点击时间框输入；← → 切换小时和分钟，↑ ↓ 调整数值")
        }.frame(maxWidth: .infinity)
    }
    private func timeBinding(_ keyPath: WritableKeyPath<NapSettings, String>) -> Binding<Date> {
        Binding(
            get: {
                let parts = store.settings[keyPath: keyPath].split(separator: ":").compactMap { Int($0) }
                return Calendar.current.date(
                    bySettingHour: parts.first ?? 9, minute: parts.last ?? 0, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                store.binding(keyPath).wrappedValue = String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
            })
    }
}

struct WeekdayStyle: ButtonStyle {
    let selected: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(
            RoundedRectangle(cornerRadius: 7).fill(selected ? NapTheme.blue : .white).overlay(
                RoundedRectangle(cornerRadius: 7).strokeBorder(NapTheme.ink, lineWidth: 2))
        )
        .background(
            RoundedRectangle(cornerRadius: 7).fill(NapTheme.ink).offset(y: selected || configuration.isPressed ? 1 : 3)
        )
        .offset(y: selected || configuration.isPressed ? 2 : 0)
    }
}

struct SoundSwitch: View {
    @ObservedObject var store: TimerStore
    var body: some View {
        Button {
            store.binding(\.sound).wrappedValue.toggle()
        } label: {
            RoundCapsule().fill(store.settings.sound ? NapTheme.green : NapTheme.line).overlay(
                RoundCapsule().stroke(NapTheme.ink, lineWidth: 2)
            )
            .overlay {
                Circle().fill(.white).overlay(Circle().strokeBorder(NapTheme.ink, lineWidth: 2)).frame(
                    width: 17, height: 17
                ).offset(x: store.settings.sound ? 8 : -8)
            }.frame(width: 43, height: 25)
        }.buttonStyle(.plain).accessibilityLabel("休息提示音").accessibilityValue(store.settings.sound ? "开启" : "关闭")
    }
}

struct EyeTip: View {
    var compact = false
    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                if !compact { SmallPill(text: "休息小贴士", fill: NapTheme.paper) }
                Text("试试 20-20-20 法则").font(NapTheme.font(14, .black))
                Text("每看屏幕 20 分钟，\n看向 6 米外，至少 20 秒。").font(NapTheme.reading(12)).foregroundStyle(NapTheme.muted)
                    .lineSpacing(3)
            }
            Spacer(minLength: 0)
            EyesIllustration().scaleEffect(compact ? 0.72 : 1).frame(
                width: compact ? 72 : 100, height: compact ? 72 : 100
            ).padding(.trailing, -6).padding(.bottom, -7)
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).sticker(NapTheme.purpleSoft, radius: 18, depth: 5)
    }
}
