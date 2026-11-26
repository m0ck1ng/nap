import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: TimerStore
    @State private var showingGuide = false
    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 650 || geometry.size.width < 860
            let split = geometry.size.width >= 860 && geometry.size.height >= 540
            VStack(alignment: .leading, spacing: compact ? 14 : 22) {
                HStack {
                    PageHeading(
                        title: "按自己的节奏，", highlighted: "好好休息。", subtitle: "设置自动保存，修改节奏会保留本轮已专注的时间。", compact: compact)
                    if !split {
                        Button {
                            showingGuide.toggle()
                        } label: {
                            Image(systemName: "questionmark.circle").accessibilityLabel("提醒怎么运行")
                        }
                        .buttonStyle(PressButtonStyle(fill: NapTheme.blueSoft, padding: 10)).help("提醒怎么运行")
                        .popover(isPresented: $showingGuide) {
                            guide.padding(12).frame(width: 360).foregroundStyle(NapTheme.ink).background(NapTheme.paper)
                        }
                    }
                }
                if split {
                    HStack(alignment: .top, spacing: 24) {
                        RhythmPanel(store: store, compact: compact).frame(width: min(420, geometry.size.width * 0.4))
                            .frame(maxHeight: .infinity, alignment: .top)
                        VStack(alignment: .leading, spacing: 20) {
                            if !compact { EyeTip() }
                            guide
                        }.frame(maxWidth: .infinity)
                    }.frame(maxHeight: .infinity)
                } else {
                    RhythmPanel(
                        store: store, compact: true, horizontalNumbers: true, sideBySide: geometry.size.height < 540
                    ).frame(maxWidth: geometry.size.height < 540 ? 900 : 620, maxHeight: .infinity, alignment: .top)
                }
            }.padding(geometry.size.width < 760 ? 16 : 24).frame(
                maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
    private var guide: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("提醒怎么运行", systemImage: "menubar.rectangle").font(NapTheme.font(16, .black))
            Text("修改休息时长只影响下一次休息；修改提醒间隔会保留已专注时间。").font(NapTheme.reading(14))
            Text("点最小化、关闭按钮或按 ⌘M，会收起到菜单栏。提醒仍会继续，选择“退出”才会停止。").font(NapTheme.reading(14))
        }.lineSpacing(4).padding(22).frame(maxWidth: .infinity, alignment: .leading).sticker(NapTheme.blueSoft)
    }
}
