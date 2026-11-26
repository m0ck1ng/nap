import SwiftUI

struct ReminderView: View {
    @ObservedObject var store: TimerStore
    @State private var showingRhythm = false
    var body: some View {
        GeometryReader { geometry in
            let split = geometry.size.width >= 880 && geometry.size.height >= 560
            let compact = geometry.size.height < 780 || geometry.size.width < 1100
            let shallow = geometry.size.height < 480
            VStack(alignment: .leading, spacing: compact ? 14 : 20) {
                if !shallow {
                    PageHeading(title: "认真工作，也要", highlighted: "好好休息。", subtitle: "把休息交给我，把目光留给窗外。", compact: compact)
                }
                if split {
                    HStack(alignment: .top, spacing: 20) {
                        VStack(spacing: compact ? 16 : 24) {
                            TimerCard(store: store, compact: compact).frame(maxHeight: .infinity)
                            TodayStatistics(store: store, compact: compact)
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                        VStack(spacing: 20) {
                            RhythmPanel(store: store, compact: compact).frame(maxHeight: .infinity, alignment: .top)
                            if geometry.size.height >= 640 { EyeTip(compact: compact) }
                        }.frame(width: min(400, max(340, geometry.size.width * 0.34))).frame(maxHeight: .infinity)
                    }
                } else {
                    TimerCard(store: store, compact: true).frame(maxHeight: .infinity)
                    TodayStatistics(store: store, compact: true, inline: shallow)
                    HStack {
                        Label("看向远处，给眼睛放个小假。", systemImage: "leaf").font(NapTheme.reading(12)).foregroundStyle(
                            NapTheme.muted)
                        Spacer(minLength: 8)
                        Button {
                            showingRhythm.toggle()
                        } label: {
                            Label("调整休息节奏", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(PressButtonStyle(fill: NapTheme.blueSoft, padding: 12))
                        .popover(isPresented: $showingRhythm, arrowEdge: .bottom) {
                            RhythmPanel(store: store, compact: true).padding(12).frame(
                                width: 400, height: min(620, max(520, geometry.size.height))
                            )
                            .foregroundStyle(NapTheme.ink).background(NapTheme.paper).environment(
                                \.locale, Locale(identifier: "zh_CN"))
                        }
                    }.padding(.bottom, 4)
                }
            }.padding(geometry.size.width < 760 ? 16 : 24).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct TimerCard: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var body: some View {
        GeometryReader { geometry in
            let horizontal = geometry.size.height < 300 && geometry.size.width >= 480
            VStack(spacing: 0) {
                HStack {
                    Label("下一次休息", systemImage: "timer").font(NapTheme.font(16, .black))
                    Spacer()
                    SmallPill(
                        text: store.status, fill: store.enabled ? NapTheme.greenSoft : NapTheme.yellowSoft,
                        dot: store.enabled)
                }.padding(.horizontal, 20).padding(.top, compact ? 14 : 20)
                if horizontal {
                    HStack(spacing: 16) {
                        TimerScene(store: store, compact: true).frame(width: geometry.size.width * 0.4)
                        VStack(spacing: 12) {
                            timerDescription.multilineTextAlignment(.center)
                            restButton
                            pauseButton
                        }.frame(maxWidth: .infinity)
                    }.padding(.horizontal, 20).padding(.vertical, 12).frame(maxHeight: .infinity)
                } else {
                    TimerScene(store: store, compact: compact).padding(.horizontal, 20).frame(maxHeight: .infinity)
                    timerDescription.padding(.bottom, compact ? 12 : 20)
                    HStack(spacing: 12) {
                        restButton
                        pauseButton
                    }.padding(.bottom, compact ? 14 : 20)
                }
                Rectangle().fill(NapTheme.ink).frame(height: 2)
                HStack {
                    Circle().fill(NapTheme.green).overlay(Circle().stroke(NapTheme.ink, lineWidth: 1)).frame(
                        width: 6, height: 6)
                    Text(store.scheduleDescription).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(store.nextDescription).lineLimit(1)
                }.font(NapTheme.font(11)).foregroundStyle(NapTheme.muted).padding(.horizontal, 17).padding(
                    .vertical, compact ? 9 : 13
                ).background(NapTheme.yellowSoft)
            }.frame(maxWidth: .infinity, maxHeight: .infinity).background(
                LinearGradient(colors: [.white, NapTheme.paper], startPoint: .top, endPoint: .bottom)
            ).clipShape(RoundedRectangle(cornerRadius: 22)).sticker()
        }
    }
    private var timerDescription: some View {
        Text("每专注 \(store.settings.interval) 分钟，给眼睛 \(store.settings.duration) 秒的小假期。").font(
            NapTheme.reading(compact ? 12 : 13)
        ).foregroundStyle(NapTheme.muted)
    }
    private var restButton: some View {
        Button(action: store.rest) { Label("现在休息一下", systemImage: "leaf") }.buttonStyle(
            PressButtonStyle(fill: NapTheme.yellow, padding: 17)
        ).disabled(store.isResting)
    }
    private var pauseButton: some View {
        Button(action: store.toggle) {
            Label(store.enabled ? "暂停提醒" : "继续提醒", systemImage: store.enabled ? "pause.fill" : "play.fill")
        }.buttonStyle(PressButtonStyle(padding: 16)).disabled(store.isResting)
    }
}

struct TimerScene: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var body: some View {
        GeometryReader { geometry in
            let diameter = max(80, min(compact ? 246 : 280, geometry.size.width - 24, geometry.size.height - 12))
            let decorated = geometry.size.width > diameter + 150 && geometry.size.height > 220
            ZStack {
                ZStack {
                    Circle().fill(NapTheme.ink).offset(y: 6)
                    Circle().fill(NapTheme.yellow).overlay(Circle().strokeBorder(NapTheme.ink, lineWidth: 3))
                    Circle().stroke(NapTheme.yellowSoft, lineWidth: diameter * 0.065).frame(
                        width: diameter * 0.895, height: diameter * 0.895)
                    Circle().trim(from: 0, to: max(0.005, 1 - store.progress)).stroke(
                        NapTheme.yellow, lineWidth: diameter * 0.065
                    ).frame(width: diameter * 0.895, height: diameter * 0.895).rotationEffect(.degrees(-90))
                    Circle().fill(NapTheme.paper).overlay(Circle().strokeBorder(NapTheme.ink, lineWidth: 2.5)).frame(
                        width: diameter * 0.78, height: diameter * 0.78)
                    DialTicks().stroke(NapTheme.ink, style: StrokeStyle(lineWidth: 2.3, lineCap: .round)).frame(
                        width: diameter * 0.74, height: diameter * 0.74)
                    VStack(spacing: 3) {
                        Text(store.countdownLabel).font(NapTheme.font(max(9, min(11, diameter * 0.05))))
                            .foregroundStyle(NapTheme.muted)
                        Text(store.isResting ? "休息中" : store.countdown).font(
                            NapTheme.font(diameter * (store.isResting ? 0.13 : 0.22), .black)
                        ).monospacedDigit()
                        Text(store.isResting ? "休息后，重新出发" : "分钟 : 秒").font(
                            NapTheme.font(max(9, min(11, diameter * 0.05)))
                        ).foregroundStyle(NapTheme.muted)
                    }
                }.frame(width: diameter, height: diameter)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .leading) {
                    if decorated {
                        SparkleShape().fill(NapTheme.yellow).overlay(SparkleShape().stroke(NapTheme.ink, lineWidth: 2))
                            .frame(width: 28, height: 39).rotationEffect(.degrees(-12)).padding(.leading, 5)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if decorated {
                        VStack(spacing: 1) {
                            Text("眼睛也要\n喘口气呀！").font(NapTheme.reading(13)).rotationEffect(.degrees(8))
                            NoteArrow().stroke(
                                NapTheme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                            ).frame(width: 47, height: 29).offset(x: -16)
                        }.padding(.top, 35)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if decorated {
                        SparkleShape().fill(NapTheme.purpleSoft).overlay(
                            SparkleShape().stroke(NapTheme.ink, lineWidth: 2)
                        ).frame(width: 18, height: 23).padding(.trailing, 24).padding(.bottom, 29)
                    }
                }
        }
    }
}

struct DialTicks: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            for index in 0..<8 {
                let angle = Double(index) * .pi / 4
                let radius = rect.width / 2 - 3
                p.move(to: CGPoint(x: rect.midX + cos(angle) * radius, y: rect.midY + sin(angle) * radius))
                p.addLine(
                    to: CGPoint(x: rect.midX + cos(angle) * (radius - 5), y: rect.midY + sin(angle) * (radius - 5)))
            }
        }
    }
}

struct TodayStatistics: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var inline = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !compact {
                HStack {
                    Text("今天，给眼睛的关照").font(NapTheme.font(14, .heavy))
                    Spacer()
                    Text("一点点，也很棒").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
                }
            }
            HStack(spacing: 12) {
                Statistic(
                    title: "完成休息", value: "\(store.completedToday)", unit: "次", fill: NapTheme.blueSoft,
                    symbol: "checkmark.circle", compact: compact, inline: inline)
                Statistic(
                    title: "累计休息",
                    value: store.restSecondsToday >= 60
                        ? String(format: "%.1f", Double(store.restSecondsToday) / 60) : "\(store.restSecondsToday)",
                    unit: store.restSecondsToday >= 60 ? "分钟" : "秒", fill: NapTheme.purpleSoft, symbol: "clock",
                    compact: compact, inline: inline)
                Statistic(
                    title: "连续关照", value: "\(store.streak)", unit: "天", fill: NapTheme.yellowSoft, symbol: "star",
                    compact: compact, inline: inline)
            }
        }
    }
}

struct Statistic: View {
    let title: String
    let value: String
    let unit: String
    let fill: Color
    let symbol: String
    var compact = false
    var inline = false
    var body: some View {
        let layout =
            inline
            ? AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 7))
        layout {
            Text(title).font(NapTheme.font(11, .heavy)).foregroundStyle(NapTheme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(NapTheme.font(compact ? 23 : 31, .black)).monospacedDigit()
                Text(unit).font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
                Spacer(minLength: 0)
            }
        }.padding(compact ? 12 : 16).frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .bottomTrailing) {
                if !inline {
                    Image(systemName: symbol).font(.system(size: 24, weight: .regular)).foregroundStyle(
                        NapTheme.ink.opacity(0.35)
                    ).padding(12)
                }
            }
            .sticker(fill, radius: 14, depth: 4, line: 2.5)
    }
}
