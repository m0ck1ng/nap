import SwiftUI

struct NapRootView: View {
    @ObservedObject var store: TimerStore
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                PaperBackground()
                VStack(spacing: 0) {
                    BrandBar(store: store, compact: geometry.size.width < 760)
                    Rectangle().fill(NapTheme.ink).frame(height: 3)
                    Group {
                        switch store.page ?? .reminder {
                        case .reminder: ReminderView(store: store)
                        case .history: HistoryView(store: store)
                        case .settings: SettingsView(store: store)
                        }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .sheet(isPresented: Binding(get: { store.showingRest }, set: { if !$0 { store.finish() } })) {
                RestSheet(store: store, compact: geometry.size.height < 620, width: min(490, geometry.size.width - 64))
            }
        }.foregroundStyle(NapTheme.ink).font(NapTheme.font(14)).tint(NapTheme.blue)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        store.minimizeToMenuBar?()
                    } label: {
                        Label("收起到菜单栏", systemImage: "arrow.up.right.square")
                    }.help("收起到菜单栏，继续定时提醒")
                }
            }
            .alert(
                "需要注意",
                isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })
            ) {
                Button("好", role: .cancel) { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
    }
}

struct BrandBar: View {
    @ObservedObject var store: TimerStore
    var compact = false
    var body: some View {
        HStack(spacing: 16) {
            HStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage ?? NSImage()).resizable().frame(width: 39, height: 39)
                VStack(alignment: .leading, spacing: 2) {
                    Text("休息一下").font(NapTheme.font(21, .black))
                    if !compact { Text("nap · 给眼睛放个小假").font(NapTheme.font(11, .bold)).foregroundStyle(NapTheme.muted) }
                }
            }
            Spacer()
            ForEach(NapPage.allCases) { page in
                Button {
                    store.page = page
                } label: {
                    if compact {
                        Image(systemName: page.symbol).accessibilityLabel(page.title)
                    } else {
                        Label(page.title, systemImage: page.symbol)
                    }
                }
                .buttonStyle(
                    PressButtonStyle(
                        fill: store.page == page ? NapTheme.yellow : NapTheme.paper, selected: store.page == page,
                        depth: 3)
                )
                .help(page.title)
            }
        }.padding(.horizontal, compact ? 16 : 24).padding(.vertical, compact ? 10 : 12).background(
            NapTheme.paper.opacity(0.9))
    }
}

struct PageHeading: View {
    let title: String
    let highlighted: String
    let subtitle: String
    var compact = false
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: compact ? 4 : 10) {
                HStack(spacing: 0) {
                    Text(title)
                    Text(highlighted).background(alignment: .bottom) {
                        Capsule().fill(NapTheme.yellow).frame(height: 12).offset(y: 1)
                    }
                }.font(NapTheme.font(compact ? 20 : 32, .black))
                if !compact { Text(subtitle).font(NapTheme.font(13)).foregroundStyle(NapTheme.muted) }
            }
            Spacer(minLength: 8)
            if !compact {
                Label(Date().formatted(.dateTime.month().day().weekday()), systemImage: "calendar").font(
                    NapTheme.font(11)
                ).foregroundStyle(NapTheme.muted)
            }
        }.padding(.vertical, compact ? 0 : 8)
    }
}
