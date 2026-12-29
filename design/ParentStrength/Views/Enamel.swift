import SwiftUI

/// Round 8 enamel palette. The older screens keep Theme.swift until they are restyled.
extension Color {
    static let enamel = Color(hex: 0x1D3F72)
    static let enamelPale = Color(hex: 0xE3EEFB)
    static let enamelDeep = Color(hex: 0x132C52)
    static let porcelain = Color(hex: 0xF5F5EF)
    static let paper = Color(hex: 0xFFFEFA)
    static let enamelInk = Color(hex: 0x17243A)
    static let enamelSoft = Color(hex: 0x48566B)
    static let sky = Color(hex: 0xD6E4E7)
    static let skyDeep = Color(hex: 0xB4CDD1)
    static let hairline = Color(hex: 0xC6D3D6)
    static let fieldLine = Color(hex: 0x76859A)
    static let pine = Color(hex: 0x2C5B55)
}

/// Family screens are read by the child at normal distance, so sizes follow the mockups and grow with the system.
private struct FamilyText: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.font(.system(size: size * min(max(scale, 1), 1.7), weight: weight))
    }
}

extension View {
    func fam(_ size: CGFloat, _ weight: Font.Weight = .regular) -> some View {
        modifier(FamilyText(size: size, weight: weight))
    }

    func card() -> some View {
        background(Color.paper, in: RoundedRectangle(cornerRadius: 22))
            .overlay { RoundedRectangle(cornerRadius: 22).strokeBorder(Color(hex: 0xDDE3E3), lineWidth: 1.5) }
    }
}

struct EnamelButton: ButtonStyle {
    var primary = true
    var height: CGFloat = 84
    var size: CGFloat = 32
    var cap: CGFloat = 44
    var radius: CGFloat = 24
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        configuration.label
            .type(size, .semibold, cap: cap)
            .multilineTextAlignment(.center)
            .foregroundStyle(!enabled ? Color.enamelSoft : primary ? .white : .enamel)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(!enabled ? Color(hex: 0xDDE1E3) : primary ? .enamel : .paper, in: shape)
            .overlay {
                if enabled {
                    if primary { shape.inset(by: 5).stroke(.white.opacity(0.5), lineWidth: 1.5) } else {
                        shape.strokeBorder(Color.enamel, lineWidth: 3)
                    }
                }
            }
            .background { if primary && enabled { shape.fill(Color.enamelDeep).offset(y: 4) } }
            .overlay { shape.fill(.black.opacity(configuration.isPressed ? 0.2 : 0)) }
            .contentShape(shape)
            .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in pressed ? .impact(weight: .light) : nil }
    }
}

extension ButtonStyle where Self == EnamelButton {
    static func enamel(height: CGFloat = 84, size: CGFloat = 32) -> EnamelButton { EnamelButton(height: height, size: size) }
    static func enamelSecond(height: CGFloat = 68, size: CGFloat = 26) -> EnamelButton {
        EnamelButton(primary: false, height: height, size: size)
    }
    static func familyMain() -> EnamelButton { EnamelButton(height: 60, size: 21, cap: 30, radius: 19) }
    static func familySecond() -> EnamelButton { EnamelButton(primary: false, height: 58, size: 19, cap: 28, radius: 19) }
}

// MARK: Marks

/// Shape and colour always travel together, so colour is never the only cue.
enum MemberMark: String, Codable, CaseIterable {
    case circle, square, begonia, diamond, hexagon, leaf

    var color: Color {
        switch self {
        case .circle: Color(hex: 0xA8384F)
        case .square: .enamel
        case .begonia: .pine
        case .diamond: Color(hex: 0x9A6417)
        case .hexagon: Color(hex: 0x2B1A51)
        case .leaf: Color(hex: 0x22808F)
        }
    }

    /// Next unused mark; repeats from the seventh elder on, where the surname tells them apart.
    static func next(after used: [MemberMark]) -> MemberMark {
        allCases.first { !used.contains($0) } ?? allCases[used.count % allCases.count]
    }
}

struct MarkShape: Shape {
    let mark: MemberMark

    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let r = CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * side, y: r.minY + y * side) }
        func polygon(_ points: [CGPoint]) -> Path {
            Path { path in
                path.addLines(points)
                path.closeSubpath()
            }
        }
        switch mark {
        case .circle: return Path(ellipseIn: r)
        case .square: return Path(roundedRect: r.insetBy(dx: side * 0.03, dy: side * 0.03), cornerRadius: side * 0.14)
        case .begonia:
            var path = Path(r.insetBy(dx: side * 0.24, dy: side * 0.24))
            for (x, y) in [(0.0, 0.0), (0.44, 0.0), (0.0, 0.44), (0.44, 0.44)] {
                path = path.union(Path(ellipseIn: CGRect(origin: point(x, y), size: CGSize(width: side * 0.56, height: side * 0.56))))
            }
            return path
        case .diamond: return polygon([point(0.5, 0), point(1, 0.5), point(0.5, 1), point(0, 0.5)])
        case .hexagon:
            return polygon([point(0.5, 0), point(0.95, 0.25), point(0.95, 0.75), point(0.5, 1), point(0.05, 0.75), point(0.05, 0.25)])
        case .leaf:
            return UnevenRoundedRectangle(topLeadingRadius: side * 0.5, bottomLeadingRadius: side * 0.08,
                                          bottomTrailingRadius: side * 0.5, topTrailingRadius: side * 0.08).path(in: r)
        }
    }
}

struct MarkBadge: View {
    let mark: MemberMark
    var text = ""
    var size: CGFloat = 46
    var outlined = false

    var body: some View {
        ZStack {
            if outlined {
                MarkShape(mark: mark).stroke(mark.color, style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
            } else {
                MarkShape(mark: mark).fill(mark.color)
            }
            Text(text)
                .font(.system(size: size * 0.5, weight: .semibold))
                .foregroundStyle(outlined ? mark.color : .white)
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Monday to Sunday. Unknown days are dashed: no message is not the same as no training.
struct WeekStrip: View {
    static let names = ["一", "二", "三", "四", "五", "六", "日"]
    let days: [MemberBoard.Day]
    let mark: MemberMark
    var size: CGFloat = 33

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                cell(Self.names[index], day).frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(days))
    }

    @ViewBuilder
    private func cell(_ name: String, _ day: MemberBoard.Day) -> some View {
        let text = Text(name).font(.system(size: size * 0.5)).foregroundStyle(Color.enamelSoft).frame(width: size, height: size)
        switch day {
        case .trained: MarkBadge(mark: mark, text: name, size: size)
        case .none: text.background(Color(hex: 0xE9EEF3), in: Circle())
        case .unknown: text.overlay { Circle().strokeBorder(Color.fieldLine, style: StrokeStyle(lineWidth: 1.8, dash: [3, 3])) }
        case .future: text
        }
    }

    static func spoken(_ days: [MemberBoard.Day]) -> String {
        func list(_ kind: MemberBoard.Day) -> String {
            days.indices.filter { days[$0] == kind }.map { "周" + names[$0] }.joined(separator: "、")
        }
        let trained = list(.trained), unknown = list(.unknown)
        return [trained.isEmpty ? "这周还没有练习记录" : "\(trained)练过", unknown.isEmpty ? "" : "\(unknown)还没收到消息"]
            .filter { !$0.isEmpty }.joined(separator: "，")
    }
}
