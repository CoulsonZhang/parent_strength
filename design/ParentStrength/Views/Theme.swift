import SwiftUI
import UIKit

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }

    static let page = Color(hex: 0xF5F5EF)
    static let ink = Color(hex: 0x1A1A1A)
    static let softInk = Color(hex: 0x4A4A4A)
    static let resting = Color(hex: 0xFFF1CC)
    static let warning = Color(hex: 0x9B1C1C)
    static let line = Color(hex: 0x767676)
    static let neutral = Color(hex: 0x333333)
}

// MARK: Type

/// The design size is the minimum. Larger system text sizes grow it up to `cap`.
private struct ScaledText: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight
    let cap: CGFloat
    @ScaledMetric private var system: CGFloat

    init(size: CGFloat, weight: Font.Weight, cap: CGFloat) {
        self.size = size
        self.weight = weight
        self.cap = cap
        let (base, style): (CGFloat, Font.TextStyle) =
            size >= 34 ? (34, .largeTitle) : size >= 28 ? (28, .title) : (17, .body)
        _system = ScaledMetric(wrappedValue: base, relativeTo: style)
    }

    func body(content: Content) -> some View {
        content.font(.system(size: min(max(size, system), max(cap, size)), weight: weight))
    }
}

extension View {
    func type(_ size: CGFloat, _ weight: Font.Weight = .regular, cap: CGFloat = 60) -> some View {
        modifier(ScaledText(size: size, weight: weight, cap: cap))
    }
}

struct SoftText: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast
    func body(content: Content) -> some View {
        content.foregroundStyle(contrast == .increased ? Color.ink : Color.softInk)
    }
}

// MARK: Buttons

struct BigButton: ButtonStyle {
    enum Kind { case filled(Color), outline, danger, inactive, selected }
    var kind: Kind
    var height: CGFloat = 80
    var size: CGFloat = 30
    var cap: CGFloat = 44
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24)
        configuration.label
            .type(size, .semibold, cap: cap)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(background, in: shape)
            .overlay { shape.strokeBorder(border, lineWidth: borderWidth) }
            .overlay { if case .filled = kind { shape.inset(by: 5).stroke(.white.opacity(0.5), lineWidth: 1.5) } }
            .background { if case let .filled(color) = kind { shape.fill(color == .warning ? Color(hex: 0x5E1010) : .enamelDeep).offset(y: 4) } }
            .overlay { shape.fill(.black.opacity(configuration.isPressed ? 0.22 : 0)) }
            .contentShape(shape)
            .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in
                pressed ? .impact(weight: .light) : nil
            }
    }

    private var foreground: Color {
        switch kind {
        case .filled: .white
        case .outline: .enamel
        case .selected: .ink
        case .danger: .warning
        case .inactive: .softInk
        }
    }
    private var background: Color {
        switch kind {
        case let .filled(color): color
        case .outline, .danger: .paper
        case .inactive: Color(hex: 0xDEDCD8)
        case .selected: .enamelPale
        }
    }
    private var border: Color {
        switch kind {
        case .filled, .inactive: .clear
        case .outline: contrast == .increased ? .ink : .enamel
        case .danger: .warning
        case .selected: .enamel
        }
    }
    private var borderWidth: CGFloat {
        switch kind {
        case .danger: return 4
        case .selected: return 5
        default: break
        }
        return contrast == .increased ? 4 : 3
    }
}

extension ButtonStyle where Self == BigButton {
    static func main(_ color: Color, height: CGFloat = 80) -> BigButton { BigButton(kind: .filled(color), height: height) }
    static func second(height: CGFloat = 64, size: CGFloat = 28) -> BigButton {
        BigButton(kind: .outline, height: height, size: size)
    }
    static var danger: BigButton { BigButton(kind: .danger, height: 64, size: 28) }
}

// MARK: Page

/// Header at the top, main button fixed at the bottom, and a middle that scrolls only when text is very large.
struct Page<Content: View, Footer: View>: View {
    var background = Color.page
    var back: (() -> Void)?
    @ViewBuilder var content: (CGFloat) -> Content
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            if let back {
                HStack {
                    Button(action: back) {
                        Label("返回", systemImage: "chevron.left")
                            .type(24, .semibold, cap: 36)
                            .foregroundStyle(Color.ink)
                            .frame(minWidth: 88, minHeight: 60, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    Spacer()
                }
                .frame(minHeight: 60)
            }
            GeometryReader { space in
                ScrollView {
                    content(space.size.height)
                        .frame(maxWidth: .infinity, minHeight: space.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            VStack(spacing: 16) { footer }
                .padding(.vertical, 16)
        }
        .padding(.horizontal, 20)
        .foregroundStyle(Color.ink)
        .background(background.ignoresSafeArea())
    }
}

struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .type(34, .bold)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .type(24)
            .lineSpacing(7)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(SoftText())
    }
}

/// A plain question or message: title, short text, then buttons.
struct MessagePage<Footer: View>: View {
    var title: String
    var text = ""
    var background = Color.page
    var back: (() -> Void)?
    @ViewBuilder var footer: Footer

    var body: some View {
        Page(background: background, back: back) { _ in
            VStack(spacing: 20) {
                Heading(title)
                if !text.isEmpty { Note(text) }
            }
            .padding(.top, back == nil ? 40 : 12)
        } footer: { footer }
    }
}

/// Repeats the answer just given, with a way to change it.
struct AnswerRow: View {
    let answer: String
    let change: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("您选的是").type(20, cap: 26).modifier(SoftText())
                Text(answer).type(25, .semibold, cap: 34)
            }
            Spacer(minLength: 0)
            Button("改", action: change).buttonStyle(.second(height: 60, size: 25)).frame(width: 84)
                .accessibilityLabel("改年龄")
        }
        .padding(.leading, 16).padding(.trailing, 8).padding(.vertical, 8)
        .background(Color.paper, in: RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(Color.hairline, lineWidth: 2) }
    }
}

/// New screens ignore touches for half a second so a double tap cannot fall through.
struct TapGuard: ViewModifier {
    /// A shaky second tap can come late. Pages where it would call 120, cancel a report or answer unread wait longer.
    static let careful = 1.0
    var seconds = 0.5
    @State private var ready = false
    func body(content: Content) -> some View {
        content
            .allowsHitTesting(ready)
            .task {
                try? await Task.sleep(for: .seconds(seconds))
                ready = true
            }
    }
}
