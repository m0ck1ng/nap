import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: TimerStore
    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: .leading, spacing: 20) {
                PageHeading(
                    title: "留给眼睛的", highlighted: "小假期。", subtitle: "每一次休息，都算数。",
                    compact: geometry.size.width < 760 || geometry.size.height < 650)
                VStack(spacing: 0) {
                    HStack {
                        Text("休息记录").font(NapTheme.font(17, .black))
                        Spacer()
                        SmallPill(text: "\(store.records.count) 次休息", fill: NapTheme.blueSoft)
                    }.padding(22)
                    if store.records.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: "leaf").font(.system(size: 38))
                            Text("第一份小假期，等你开启").font(NapTheme.font(20, .black))
                            Text("完成一次休息，就会在这里留下记录。").font(NapTheme.reading(14)).foregroundStyle(NapTheme.muted)
                            Button("现在休息一下", action: store.rest).buttonStyle(PressButtonStyle(fill: NapTheme.yellow))
                        }.frame(maxWidth: .infinity).padding(.vertical, 48)
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(store.records.suffix(100).reversed()) { record in
                                    HStack(spacing: 12) {
                                        Image(systemName: record.completed ? "checkmark.circle" : "clock")
                                            .foregroundStyle(NapTheme.green)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(record.completed ? "好好休息了一会儿" : "提前结束的小休息").font(
                                                NapTheme.font(14, .heavy))
                                            Text(record.date, format: .dateTime.month().day().hour().minute()).font(
                                                NapTheme.font(11)
                                            ).foregroundStyle(NapTheme.muted)
                                        }
                                        Spacer()
                                        Text("\(record.seconds) 秒").monospacedDigit()
                                    }.padding(.horizontal, 23).padding(.vertical, 15)
                                    Rectangle().fill(NapTheme.line).frame(height: 1).padding(.horizontal, 23)
                                }
                            }
                        }
                    }
                }.sticker()
            }.padding(geometry.size.width < 760 ? 16 : 24).frame(
                maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}
