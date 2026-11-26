import SwiftUI

enum NapTheme {
    static let paper = Color(red: 1, green: 253.0 / 255, blue: 247.0 / 255)
    static let ink = Color(red: 31.0 / 255, green: 34.0 / 255, blue: 51.0 / 255)
    static let muted = Color(red: 91.0 / 255, green: 96.0 / 255, blue: 114.0 / 255)
    static let line = Color(red: 226.0 / 255, green: 228.0 / 255, blue: 238.0 / 255)
    static let blue = Color(red: 47.0 / 255, green: 125.0 / 255, blue: 1)
    static let purple = Color(red: 139.0 / 255, green: 92.0 / 255, blue: 246.0 / 255)
    static let green = Color(red: 34.0 / 255, green: 197.0 / 255, blue: 94.0 / 255)
    static let yellow = Color(red: 1, green: 210.0 / 255, blue: 63.0 / 255)
    static let blueSoft = Color(red: 227.0 / 255, green: 237.0 / 255, blue: 1)
    static let purpleSoft = Color(red: 236.0 / 255, green: 228.0 / 255, blue: 1)
    static let greenSoft = Color(red: 220.0 / 255, green: 247.0 / 255, blue: 230.0 / 255)
    static let yellowSoft = Color(red: 1, green: 243.0 / 255, blue: 194.0 / 255)
    static func font(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .custom("Nunito", size: size).weight(weight)
    }
    static func reading(_ size: CGFloat) -> Font { .custom("Songti SC", size: size) }
}

struct PaperBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                NapTheme.paper
                RadialGradient(
                    colors: [NapTheme.purple.opacity(0.16), .clear], center: .topTrailing, startRadius: 0,
                    endRadius: geo.size.width * 0.65)
                RadialGradient(
                    colors: [NapTheme.blue.opacity(0.14), .clear], center: .topLeading, startRadius: 0,
                    endRadius: geo.size.width * 0.6)
                RadialGradient(
                    colors: [NapTheme.green.opacity(0.14), .clear], center: .bottom, startRadius: 0,
                    endRadius: geo.size.width * 0.65)
            }
        }.ignoresSafeArea()
    }
}

struct StickerSurface: ViewModifier {
    var fill: Color = .white
    var radius: CGFloat = 22
    var depth: CGFloat = 6
    var line: CGFloat = 3
    func body(content: Content) -> some View {
        content.background(RoundedRectangle(cornerRadius: radius).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: radius).strokeBorder(NapTheme.ink, lineWidth: line))
            .background(RoundedRectangle(cornerRadius: radius).fill(NapTheme.ink).offset(y: depth))
    }
}
extension View {
    func sticker(_ fill: Color = .white, radius: CGFloat = 22, depth: CGFloat = 6, line: CGFloat = 3) -> some View {
        modifier(StickerSurface(fill: fill, radius: radius, depth: depth, line: line))
    }
}

struct PressButtonStyle: ButtonStyle {
    var fill: Color = .white
    var selected = false
    var radius: CGFloat = 11
    var depth: CGFloat = 4
    var padding: CGFloat = 11
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isFocused) private var focused
    @State private var hovered = false
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed || selected
        return configuration.label.font(NapTheme.font(13, .heavy)).foregroundStyle(NapTheme.ink)
            .padding(.horizontal, padding).padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: radius).fill(fill).overlay(
                    RoundedRectangle(cornerRadius: radius).strokeBorder(NapTheme.ink, lineWidth: 2.5))
            )
            .background(RoundedRectangle(cornerRadius: radius).fill(NapTheme.ink).offset(y: pressed ? 0 : depth))
            .overlay(
                RoundedRectangle(cornerRadius: radius + 3).stroke(focused ? NapTheme.blue : .clear, lineWidth: 3)
                    .padding(-4)
            )
            .offset(y: pressed ? depth : 0).opacity(enabled ? 1 : 0.55)
            .brightness(hovered && enabled ? 0.015 : 0).onHover { hovered = $0 }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.1), value: pressed)
    }
}

struct SmallPill: View {
    let text: String
    var fill = NapTheme.greenSoft
    var dot = false
    var body: some View {
        HStack(spacing: 5) {
            if dot {
                Circle().fill(NapTheme.green).overlay(Circle().stroke(NapTheme.ink, lineWidth: 1)).frame(
                    width: 7, height: 7)
            }
            Text(text).font(NapTheme.font(11, .heavy))
        }.padding(.horizontal, 8).padding(.vertical, 4).background(
            RoundCapsule().fill(fill).overlay(RoundCapsule().stroke(NapTheme.ink, lineWidth: 2)))
    }
}

struct RoundCapsule: Shape {
    func path(in rect: CGRect) -> Path {
        let r = rect.height / 2
        let c = r * 0.55228475
        let w = rect.width
        let h = rect.height
        return Path { p in
            p.move(to: CGPoint(x: r, y: 0))
            p.addLine(to: CGPoint(x: w - r, y: 0))
            p.addCurve(
                to: CGPoint(x: w, y: r), control1: CGPoint(x: w - r + c, y: 0), control2: CGPoint(x: w, y: r - c))
            p.addCurve(
                to: CGPoint(x: w - r, y: h), control1: CGPoint(x: w, y: r + c), control2: CGPoint(x: w - r + c, y: h))
            p.addLine(to: CGPoint(x: r, y: h))
            p.addCurve(to: CGPoint(x: 0, y: r), control1: CGPoint(x: r - c, y: h), control2: CGPoint(x: 0, y: r + c))
            p.addCurve(to: CGPoint(x: r, y: 0), control1: CGPoint(x: 0, y: r - c), control2: CGPoint(x: r - c, y: 0))
            p.closeSubpath()
        }
    }
}

struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        return Path { p in
            p.move(to: CGPoint(x: w * 0.5, y: 0))
            for point in [
                CGPoint(x: w * 0.63, y: h * 0.36), CGPoint(x: w, y: h * 0.5), CGPoint(x: w * 0.63, y: h * 0.63),
                CGPoint(x: w * 0.5, y: h), CGPoint(x: w * 0.36, y: h * 0.63), CGPoint(x: 0, y: h * 0.5),
                CGPoint(x: w * 0.36, y: h * 0.36),
            ] { p.addLine(to: point) }
            p.closeSubpath()
        }
    }
}

struct NoteArrow: Shape {
    func path(in rect: CGRect) -> Path {
        Path { p in
            p.move(to: CGPoint(x: rect.width * 0.9, y: 0))
            p.addCurve(
                to: CGPoint(x: rect.width * 0.12, y: rect.height * 0.5),
                control1: CGPoint(x: rect.width * 0.85, y: rect.height),
                control2: CGPoint(x: rect.width * 0.4, y: rect.height * 0.9))
            p.addLine(to: CGPoint(x: rect.width * 0.17, y: rect.height * 0.9))
            p.move(to: CGPoint(x: rect.width * 0.12, y: rect.height * 0.5))
            p.addLine(to: CGPoint(x: rect.width * 0.38, y: rect.height * 0.43))
        }
    }
}

struct EyesIllustration: View {
    var body: some View {
        ZStack {
            HStack(spacing: 2) {
                ForEach(0..<2) { _ in
                    ZStack {
                        Ellipse().fill(NapTheme.paper).overlay(Ellipse().stroke(NapTheme.ink, lineWidth: 2.5)).frame(
                            width: 31, height: 45)
                        Ellipse().fill(NapTheme.ink).frame(width: 12, height: 21).offset(x: 5, y: 2)
                        Circle().fill(.white).frame(width: 4, height: 4).offset(x: 7, y: -3)
                    }
                }
            }.rotationEffect(.degrees(10))
            SparkleShape().fill(NapTheme.yellow).overlay(SparkleShape().stroke(NapTheme.ink, lineWidth: 2)).frame(
                width: 16, height: 20
            ).offset(x: -37, y: -37)
            SparkleShape().fill(NapTheme.yellow).overlay(SparkleShape().stroke(NapTheme.ink, lineWidth: 2)).frame(
                width: 13, height: 17
            ).offset(x: 38, y: 26)
            Path { p in
                p.move(to: CGPoint(x: 38, y: 78))
                p.addQuadCurve(to: CGPoint(x: 63, y: 76), control: CGPoint(x: 50, y: 88))
            }.stroke(NapTheme.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }.frame(width: 100, height: 100)
    }
}
