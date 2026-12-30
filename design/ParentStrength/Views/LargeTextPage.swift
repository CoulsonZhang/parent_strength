import SwiftUI

/// The safety, pause and preparation pages when the phone's text is set larger than usual. Same words, same buttons and
/// same handlers as the drawn page, read from Windows.json, but laid out by the system so the text can really grow.
/// The scene stays while everything fits. After that the words scroll, and the buttons stay at the bottom.
struct LargeTextPage: View {
    /// 12 is left out: its instruction is already as large as one line allows.
    static let pages: Set<Int> = [11, 30, 31, 32, 33, 42, 86, 96]

    let id: Int
    let who: String
    let date: Date
    let words: [Int: String]
    let selected: Set<String>
    let disabled: Set<String>
    let growth: CGFloat?
    let tap: (String) -> Void
    @Environment(\.dynamicTypeSize) private var type

    struct Action { let item: WindowItem; let words: String; let icon: WindowItem? }

    private var small: Bool { UIScreen.main.bounds.height / UIScreen.main.bounds.width < 1.95 }
    private var layout: WindowLayout { .of(id, small) }

    // MARK: What is on the page

    /// Buttons from top to bottom, except 返回 and the answers of question 2.
    static func actions(_ layout: WindowLayout, _ id: Int, words: [Int: String], disabled: Set<String>) -> [Action] {
        layout.items.filter { $0.button == true }.sorted { $0.y < $1.y }.map { button in
            let label = layout.items.first { $0.key == button.key && $0.text != nil }
            let text = WindowArt.waits(id, button.key, disabled) ? WindowArt.chooseFirst : words[label?.index ?? -1] ?? label?.text ?? button.key!
            return Action(item: button, words: text, icon: layout.items.first { $0.key == button.key && $0.name?.hasPrefix("icon_") == true && $0.role != "check" })
        }
    }
    private var all: [Action] { Self.actions(layout, id, words: words, disabled: disabled) }
    private var back: Action? { all.first { $0.item.key == "返回" } }
    /// What cannot wait comes first, so it is on screen before anyone scrolls.
    static let urgentFirst = ["胸口痛\n喘不上气", "头晕"]
    static func answers(_ all: [Action]) -> [Action] {
        let rest = all.filter { !["返回", "下一步"].contains($0.item.key!) }.sorted { ($0.item.y, $0.item.x) < ($1.item.y, $1.item.x) }
        return urgentFirst.compactMap { key in rest.first { $0.item.key == key } } + rest.filter { !urgentFirst.contains($0.item.key!) }
    }
    private var answers: [Action] { id == 42 ? Self.answers(all) : [] }
    private var buttons: [Action] { all.filter { a in a.item.key != "返回" && !answers.contains { $0.item.key == a.item.key } } }
    /// Words that are not on a button. The largest one is the heading.
    private var texts: [WindowItem] { layout.items.filter { $0.text != nil && $0.key == nil } }
    private var heading: WindowItem? { texts.max { $0.size! < $1.size! } }

    // MARK: Sizes

    /// Grows with the phone's setting. The ceilings are the sizes in DESIGN37, where every line still holds six characters.
    static func size(_ base: CGFloat, upTo limit: CGFloat, _ type: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(type))
        return max(base, min(limit, UIFontMetrics(forTextStyle: .body).scaledValue(for: base, compatibleWith: traits)))
    }
    private func size(_ base: CGFloat, _ limit: CGFloat) -> CGFloat { Self.size(base, upTo: limit, type) }
    private var width: CGFloat { UIScreen.main.bounds.width - 40 }

    /// Breaks after punctuation, never inside a phrase that would have fitted on a line of its own.
    static func broken(_ text: String, size: CGFloat, bold: Bool, width: CGFloat) -> String {
        let font = UIFont(name: bold ? "PingFangSC-Semibold" : "PingFangSC-Regular", size: size) ?? .systemFont(ofSize: size)
        func wide(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
        return text.components(separatedBy: "\n").flatMap { line -> [String] in
            var phrases = [""]
            for c in line { phrases[phrases.count - 1].append(c); if "，、。？".contains(c) { phrases.append("") } }
            var rows = [""]
            for phrase in phrases where !phrase.isEmpty {
                // 家里人 stays in one piece when the phrase itself is too long for a line.
                if wide(phrase) > width, let family = phrase.range(of: "家里人"), wide(String(phrase[..<family.upperBound])) <= width {
                    if !rows.last!.isEmpty { rows.append("") }
                    rows[rows.count - 1] = String(phrase[..<family.upperBound]); rows.append(String(phrase[family.upperBound...]))
                } else if rows.last!.isEmpty || wide(rows.last! + phrase) <= width { rows[rows.count - 1] += phrase } else { rows.append(phrase) }
            }
            return rows
        }.joined(separator: "\n")
    }

    private func line(_ text: String, _ size: CGFloat, bold: Bool = true, colour: String?, width: CGFloat? = nil) -> some View {
        Text(verbatim: Self.broken(text, size: size, bold: bold, width: width ?? self.width))
            .font(.custom(bold ? "PingFangSC-Semibold" : "PingFangSC-Regular", fixedSize: size))
            .foregroundStyle(paint(colour)).fixedSize(horizontal: false, vertical: true)
    }
    private func said(_ text: String) -> String { text.replacingOccurrences(of: "\n", with: "，") }

    // MARK: Page

    /// The pages around this one draw to the edges of the screen, so the camera and the home bar are kept clear here.
    private var insets: UIEdgeInsets {
        UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first?.safeAreaInsets }.first ?? .zero
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            if id != 11 && id != 42 { page(scene: true) { said } }
            page { said }
            page {
                ScrollView { said.padding(.bottom, 12) }
                    .scrollBounceBehavior(.basedOnSize).scrollIndicatorsFlash(onAppear: true)
                    .overlay(alignment: .bottom) { Rectangle().fill(paint(Tone.blue)).frame(height: 3) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(paint(layout.bg)).ignoresSafeArea()
    }

    private func page(scene: Bool = false, @ViewBuilder middle: () -> some View) -> some View {
        VStack(spacing: 0) {
            if scene { art } else if let back { exit(back).padding(.horizontal, 20).padding(.vertical, 6).frame(maxWidth: .infinity, alignment: .leading) }
            middle().padding(.top, scene ? 10 : 2)
            Spacer(minLength: small ? 6 : 12)
            VStack(spacing: small ? 8 : 12) { ForEach(buttons.indices, id: \.self) { control(buttons[$0]) } }
                .padding(.horizontal, 20).padding(.bottom, max(10, insets.bottom))
        }
        .padding(.top, scene ? 0 : max(8, insets.top))
    }

    /// The upper part of the drawn page, without its words and buttons.
    private var art: some View {
        let scale = UIScreen.main.bounds.width / (small ? 375 : 393)
        let height = layout.items.filter { $0.fill == Tone.blue && $0.h == 7 }.map(\.rect.maxY).min() ?? 0
        return WindowArt(id: id, se: small, who: who, date: date, growth: growth, hides: { $0.text != nil || $0.key != nil }, band: 0..<height)
            .accessibilityHidden(true)
            .scaleEffect(scale, anchor: .topLeading).frame(width: UIScreen.main.bounds.width, height: height * scale, alignment: .topLeading)
            .overlay(alignment: .topLeading) { if let back { exit(back, limit: 25).offset(x: back.item.x * scale, y: back.item.y * scale) } }
    }

    private var said: some View {
        VStack(alignment: .leading, spacing: small ? 4 : 8) {
            if id == 11 { things } else {
                ForEach(texts.indices, id: \.self) { i in
                    let item = texts[i], text = words[item.index ?? -1] ?? item.text!, title = item.index == heading?.index
                    line(text, title ? size(small ? 32 : 38, 58) : id == 42 ? size(22, 34) : size(24, 53), bold: (item.weight ?? 400) >= 600, colour: item.colour)
                        .accessibilityLabel(said(text)).accessibilityAddTraits(title ? .isHeader : [])
                }
                if id == 42 { ForEach(answers.indices, id: \.self) { answer(answers[$0]) } }
            }
        }
        .padding(.horizontal, 20).frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 11: the numbered things, from top to bottom.
    private var things: some View {
        let rows = texts.sorted { $0.rect.midY < $1.rect.midY }
        let numbers = rows.filter { Int($0.text!) != nil }, names = rows.filter { Int($0.text!) == nil }
        let big = size(25, 53)
        return ForEach(numbers.indices, id: \.self) { i in
            HStack(alignment: .top, spacing: 12) {
                Text(numbers[i].text!).font(.custom("PingFangSC-Semibold", fixedSize: big * 0.8)).foregroundStyle(.white)
                    .frame(width: big * 1.35, height: big * 1.35).background(paint(Tone.blue), in: Circle())
                line(names[i].text!, big, colour: Tone.ink, width: width - big * 1.35 - 12)
            }
            .padding(.vertical, 6)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(numbers[i].text!)，\(names[i].text!)")
        }
    }

    // MARK: Buttons

    private func exit(_ action: Action, limit: CGFloat = 30) -> some View {
        Button { tap(action.item.key!) } label: {
            HStack(spacing: 2) {
                Image("icon_back").resizable().frame(width: 26, height: 26).accessibilityHidden(true)
                Text(action.words).font(.custom("PingFangSC-Semibold", fixedSize: size(22, limit)))
            }
            .foregroundStyle(paint(Tone.blue)).padding(.leading, 10).padding(.trailing, 18).frame(minWidth: 105, minHeight: 52)
            .background(paint(Tone.paper), in: RoundedRectangle(cornerRadius: 18)).overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(paint(Tone.blue), lineWidth: 2.5) }
        }
        .buttonStyle(PressDim()).accessibilityIdentifier(action.item.key!)
    }

    private func answer(_ action: Action) -> some View {
        let key = action.item.key!, on = selected.contains(key), shape = RoundedRectangle(cornerRadius: 24)
        return Button { tap(key) } label: {
            HStack {
                line(action.words, size(28, 53), colour: on ? Tone.white : Tone.ink)
                Spacer(minLength: 8)
                if on { Image("icon_yes").resizable().foregroundStyle(.white).frame(width: 40, height: 40).accessibilityHidden(true) }
            }
            .padding(.horizontal, 16).padding(.vertical, 10).frame(minHeight: 64)
            .background(paint(on ? Tone.blue : Tone.paper), in: shape).overlay { if !on { shape.strokeBorder(paint(Tone.line), lineWidth: 2.5) } }
        }
        .buttonStyle(PressDim()).accessibilityLabel(said(action.words)).accessibilityIdentifier(key).accessibilityAddTraits(on ? .isSelected : [])
    }

    private func control(_ action: Action) -> some View {
        let item = action.item, key = item.key!, off = disabled.contains(key), waits = WindowArt.waits(id, key, disabled)
        // 120 and the main button are larger than the others, as on the drawn page.
        let main = item.fill != Tone.paper, shape = RoundedRectangle(cornerRadius: 26)
        let big = main ? size(key == "拨打 120" ? 36 : 38, key == "拨打 120" ? 48 : 46) : size(26, 40)
        let ink = waits ? "#48566B" : main ? Tone.white : item.edge ?? Tone.blue
        let taken: CGFloat = 28 + (action.icon == nil ? 0 : big * 0.9 + 10)
        return Button { tap(key) } label: {
            HStack(spacing: 10) {
                if let icon = action.icon { Image(icon.name!).resizable().frame(width: big * 0.9, height: big * 0.9).accessibilityHidden(true) }
                line(action.words, big, colour: ink, width: width - taken).multilineTextAlignment(.center)
            }
            .foregroundStyle(paint(ink)).padding(.horizontal, 14).padding(.vertical, small ? 4 : 8)
            .frame(maxWidth: .infinity, minHeight: main ? (small ? 84 : 100) : (small ? 64 : 72))
            .background(paint(waits ? "#D9DDDC" : item.fill), in: shape).overlay { if !main { shape.strokeBorder(paint(item.edge ?? Tone.blue), lineWidth: 3) } }
            .opacity(off && !waits ? 0.45 : 1)
        }
        .buttonStyle(PressDim()).disabled(off).accessibilityLabel(said(action.words)).accessibilityIdentifier(key)
    }
}

/// A button that carries its own words darkens as a whole.
private struct PressDim: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.brightness(configuration.isPressed ? -0.12 : 0).contentShape(Rectangle())
    }
}
