import SwiftUI

struct LandscapeShape: Shape {
    var foreground = false
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 0, y: rect.height * (foreground ? 1 : 0.8)))
            p.addCurve(
                to: CGPoint(x: rect.width, y: rect.height * (foreground ? 0.75 : 0.9)),
                control1: CGPoint(x: rect.width * 0.35, y: rect.height * (foreground ? 0.1 : -0.05)),
                control2: CGPoint(x: rect.width * 0.65, y: rect.height * 1.35))
            p.addLine(to: CGPoint(x: rect.width, y: rect.height))
            p.addLine(to: CGPoint(x: 0, y: rect.height))
            p.closeSubpath()
        }
    }
}

struct RestLandscape: View {
    var height: CGFloat = 116
    var body: some View {
        ZStack {
            NapTheme.blueSoft
            Circle().fill(NapTheme.yellow).overlay(Circle().stroke(NapTheme.ink, lineWidth: 3)).frame(
                width: 43, height: 43
            ).offset(x: 95, y: -height * 0.22)
            LandscapeShape().fill(NapTheme.greenSoft).overlay(LandscapeShape().stroke(NapTheme.ink, lineWidth: 2.5))
            LandscapeShape(foreground: true).fill(NapTheme.green).overlay(
                LandscapeShape(foreground: true).stroke(NapTheme.ink, lineWidth: 2.5))
        }.frame(height: height).compositingGroup().clipShape(RoundCapsule()).overlay(
            RoundCapsule().stroke(NapTheme.ink, lineWidth: 3))
    }
}

struct RestSheet: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var width: CGFloat = 490
    var body: some View {
        VStack(spacing: compact ? 12 : 17) {
            HStack {
                SmallPill(text: "眼睛的小假期", fill: NapTheme.greenSoft)
                Spacer()
                Button(action: store.finish) { Image(systemName: "xmark").font(.system(size: 11, weight: .bold)) }
                    .buttonStyle(PressButtonStyle(fill: NapTheme.paper, radius: 999, depth: 2, padding: 9))
                    .accessibilityLabel("结束本次休息")
            }
            RestLandscape(height: compact ? 76 : 116).padding(.top, 4)
            Text("休息一下，好好看世界。").font(NapTheme.font(compact ? 22 : 25, .black))
            Text("把目光移向远处，放松肩膀，慢慢眨眨眼。").font(NapTheme.reading(13)).foregroundStyle(NapTheme.muted)
            VStack(spacing: 4) {
                Text(store.countdown).font(NapTheme.font(compact ? 54 : 72, .black)).monospacedDigit()
                Text("留给眼睛的时间").font(NapTheme.font(11)).foregroundStyle(NapTheme.muted)
            }
            GeometryReader { geo in
                Capsule().fill(NapTheme.greenSoft).overlay(alignment: .leading) {
                    Capsule().fill(NapTheme.green).frame(width: geo.size.width * max(0, 1 - store.progress))
                }.overlay(Capsule().strokeBorder(NapTheme.ink, lineWidth: 2))
            }.frame(height: 12).padding(.horizontal, 24)
            HStack(spacing: 13) {
                Button(action: store.finish) { Label("我休息好了", systemImage: "checkmark") }.buttonStyle(
                    PressButtonStyle(fill: NapTheme.yellow, padding: 15)
                ).keyboardShortcut(.defaultAction)
                Button(action: store.snooze) { Label("5 分钟后提醒", systemImage: "clock") }.buttonStyle(
                    PressButtonStyle(padding: 13))
            }.padding(.top, 4)
            Text(store.settings.sound ? "不用一直看着倒计时，到时间会叮一声。" : "提示音已关闭，休息结束后面板会自动关闭。").font(NapTheme.font(11))
                .foregroundStyle(NapTheme.muted).padding(.top, 4)
        }.padding(compact ? 20 : 24).frame(width: width).background(.white).foregroundStyle(NapTheme.ink).overlay(
            alignment: .top
        ) { Rectangle().fill(NapTheme.green).frame(height: 8) }.clipShape(RoundedRectangle(cornerRadius: 22)).overlay(
            RoundedRectangle(cornerRadius: 22).strokeBorder(NapTheme.ink, lineWidth: 3))
    }
}
