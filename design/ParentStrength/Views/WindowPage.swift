import SwiftUI

// Every screen is a room above a blue line and buttons below it, measured in points from the full screen.
// Windows.json comes from tools/v26/windows.py. Do not edit it by hand.

/// The date the pages show. Demo launches pin it, so a screenshot never depends on the hour it was taken.
enum Today {
    static var now: Date {
        #if DEBUG
        if let pinned = Demo.now { return pinned }
        #endif
        return .now
    }
}

struct WindowItem: Decodable {
    struct Frame: Decodable { let x, y, w, h: CGFloat; let radius: CGFloat? }
    struct Ring: Decodable { let colour: String; let width: CGFloat }
    struct Drop: Decodable { let colour: String; let y: CGFloat }
    struct Under: Decodable { let colour: String; let y, spread: CGFloat }
    struct Inner: Decodable { let colour: String; let inset, width: CGFloat }
    struct Glow: Decodable { let colour: String; let y, blur, spread: CGFloat }
    struct Line: Decodable {
        let text: String
        let x, w, baseline: CGFloat
        init(from decoder: Decoder) throws {
            var row = try decoder.unkeyedContainer()
            text = try row.decode(String.self)
            x = try row.decode(CGFloat.self); w = try row.decode(CGFloat.self); baseline = try row.decode(CGFloat.self)
        }
    }
    let x, y, w, h: CGFloat
    let radius, stroke, grow, rotate, size, step, after, kern: CGFloat?
    /// The radius of the lower left corner, where a speech bubble points at whoever speaks.
    let tail: CGFloat?
    let name, text, colour, fill, edge, key, align, role, style: String?
    let index, weight: Int?
    let button, din: Bool?
    let clip: Frame?
    let ring: Ring?, drop: Drop?, inner: Inner?, glow: Glow?
    /// Plates that stick out below, lowest first.
    let under: [Under]?
    /// The colour of the sky in each solar term, for pages with a plain strip instead of a window.
    let skies: [String]?
    let box: [CGFloat]?
    let lines: [Line]?
    var rect: CGRect { CGRect(x: x, y: y, width: w, height: h) }
}

struct WindowLayout: Decodable {
    struct Month: Decodable {
        let x0, dx, base, dy, size: CGFloat
        let future: String
        let seal, sx, sy: CGFloat?
        let name: String?
    }
    let bg: String
    let items: [WindowItem]
    /// What the design shows as chosen. Only used to know which way a tile has to change.
    let on: Set<String>
    let cal: Month?

    static let all: [String: WindowLayout] = {
        let url = Bundle.main.url(forResource: "Windows", withExtension: "json")!
        return try! JSONDecoder().decode([String: WindowLayout].self, from: Data(contentsOf: url))
    }()
    static func of(_ id: Int, _ se: Bool) -> WindowLayout { all["\(id)se"].flatMap { se ? $0 : nil } ?? all["\(id)pro"]! }
    static func hasSmall(_ id: Int) -> Bool { all["\(id)se"] != nil }
}

func paint(_ value: String?) -> Color {
    guard let parts = value?.split(separator: " "), let first = parts.first,
          let hex = UInt32(first.dropFirst(), radix: 16) else { return .clear }
    return Color(hex: hex).opacity(parts.count == 3 ? Double(parts[2]) ?? 1 : 1)
}

enum Tone {
    static let blue = "#1D3F72", ink = "#17243A", paper = "#FFFEFA", line = "#76859A", deep = "#132C52", white = "#FFFFFF"
}

/// Scales the design to the phone. A page without a small layout scrolls on a small phone instead of being squashed.
struct WindowStage<Content: View>: View {
    let id: Int
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
        GeometryReader { geo in
            // From the screen, not from the space left: a keyboard must not switch the layout.
            let screen = UIScreen.main.bounds.size
            let small = screen.height / screen.width < 1.95
            let se = small && WindowLayout.hasSmall(id)
            let size = se ? CGSize(width: 375, height: 667) : CGSize(width: 393, height: 852)
            let x = geo.size.width / size.width
            let page = ZStack(alignment: .topLeading) { content(se) }
                .frame(width: size.width, height: size.height, alignment: .topLeading).clipped()
            if small && !se {
                ScrollView {
                    page.scaleEffect(x, anchor: .topLeading).frame(width: geo.size.width, height: size.height * x, alignment: .topLeading)
                }
            } else {
                page.scaleEffect(x: x, y: geo.size.height / size.height, anchor: .topLeading)
            }
        }
        .background(paint(WindowLayout.of(id, false).bg)).ignoresSafeArea()
    }
}

/// Draws one page, or a horizontal slice of it, exactly where the design put it. Nothing in here can be tapped.
struct WindowArt: View {
    let id: Int
    let se: Bool
    var who = "min"
    var date = Today.now
    var words: [Int: String] = [:]
    var selected: Set<String> = []
    var disabled: Set<String> = []
    var growth: CGFloat?
    var pose: String?
    var count = 1
    /// Nil when the page is not about whether somebody trained today.
    var trained: Bool?
    /// 0 is a closed curtain, 7 an open one. Nil leaves the window as designed.
    var curtain: Int?
    var hides: (WindowItem) -> Bool = { _ in false }
    /// Only this band of the page, moved to the top.
    var pulse: Double?
    var watchPreview = false
    /// Read as "还剩 9 秒", instead of a number and a unit apart.
    var secondsLeft: Int?
    var band: Range<CGFloat>?
    @Environment(\.accessibilityReduceMotion) private var reduce

    private var layout: WindowLayout { .of(id, se) }
    private var height: CGFloat? {
        #if DEBUG
        // The mockups drew the mountain at a sample height. A comparison uses that height, never the live one.
        if Demo.touring && (12...33).contains(id) && id != 13 && Demo.step?.options["demoAt"] == nil { return nil }
        #endif
        return growth
    }
    private var width: CGFloat { se ? 375 : 393 }

    var body: some View {
        let layout = layout
        let top = band?.lowerBound ?? 0
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(layout.items.indices, id: \.self) { i in
                let item = layout.items[i]
                if item.name?.hasPrefix("today_train") == true, let pulse, !reduce {
                    let amount = (1-cos(pulse * .pi * 2 / 5))/2
                    ForEach([54,28],id:\.self) { extra in
                        let diameter = 2 * ((se ? 52.0 : 62.0)+Double(extra)*amount)
                        Circle().fill(Color(hex:0xFFF6E0).opacity(extra == 54 ? 0.4 : 0.6))
                            .frame(width:diameter,height:diameter).position(x:302,y:se ? 92 : 152)
                    }
                }
                if band?.contains(item.y + item.h / 2) ?? true, !hides(item) { draw(item, layout) }
            }
        }
        .frame(width: width, height: se ? 667 : 852, alignment: .topLeading)
        .offset(y: -top)
        .frame(width: width, height: band.map { $0.upperBound - $0.lowerBound } ?? (se ? 667 : 852), alignment: .topLeading)
        .clipped()
        .allowsHitTesting(false)
    }

    @ViewBuilder private func draw(_ item: WindowItem, _ layout: WindowLayout) -> some View {
        if item.text != nil { text(item, layout) } else if item.name != nil { picture(item, layout) } else { box(item, layout) }
    }

    // MARK: State

    private static let choices: Set<Int> = [40, 42, 43, 46, 61, 62]
    private static let actions: Set<String> = ["返回", "下一步", "好了", "就这样", "不用改", "就这样改", "就这样叫"]

    /// Nil when the item does not belong to something that can be chosen.
    private func chosen(_ item: WindowItem) -> Bool? {
        guard let key = item.key else { return nil }
        if id == 77 { return key == "能看" ? words[3] != "看不到" : key == "看不到" ? false : nil }
        if id == 83 { return key == "会做" ? true : key == "先不做" ? words[7] == "会做" : nil }
        guard id == 4 ? Companion(rawValue: key) != nil : Self.choices.contains(id) && !Self.actions.contains(key) else { return nil }
        return selected.contains(key)
    }
    /// A frame is 2.5 pt inside the tile, a filled tile has none, so left-aligned contents move by that much.
    private func nudge(_ item: WindowItem, _ layout: WindowLayout) -> CGFloat {
        guard [40, 43, 46, 61].contains(id), let key = item.key, let on = chosen(item) else { return 0 }
        return layout.on.contains(key) == on ? 0 : on ? -2.5 : 2.5
    }
    /// "接上" is drawn grey until all six digits are in.
    private func ready(_ item: WindowItem) -> Bool { (id == 75 || id == 91) && item.key == "接上" && !disabled.contains("接上") }
    /// Pages where something must be chosen first. Until then the blue button is the grey one of page 75, and says why.
    static let gated: [Int: String] = [40: "下一步", 42: "下一步", 43: "好了", 46: "就这样"]
    static let chooseFirst = "先选一个"
    static func waits(_ id: Int, _ key: String?, _ disabled: Set<String>) -> Bool {
        guard let key else { return false }
        return gated[id] == key && disabled.contains(key)
    }
    private func waiting(_ item: WindowItem) -> Bool { Self.waits(id, item.key, disabled) }
    /// The design shows the current month, where "下月" is grey.
    private func forward(_ item: WindowItem) -> Bool { [50, 51, 71].contains(id) && item.key == "下月" && !disabled.contains("下月") }
    private func faded(_ item: WindowItem) -> Double {
        guard let key = item.key, disabled.contains(key), !waiting(item), !["接上", "下月", "先不做"].contains(key) else { return 1 }
        return 0.45
    }

    // MARK: Boxes

    @ViewBuilder private func box(_ item: WindowItem, _ layout: WindowLayout) -> some View {
        let shape = RoundedRectangle(cornerRadius: item.radius ?? 0, style: .circular)
        let on = chosen(item)
        if let tail = item.tail, let radius = item.radius {
            let bubble = UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: tail, bottomTrailingRadius: radius, topTrailingRadius: radius, style: .circular)
            bubble.fill(paint(item.fill)).overlay { bubble.strokeBorder(paint(item.edge), lineWidth: item.stroke ?? 0) }
                .frame(width: item.w, height: item.h).position(x: item.rect.midX, y: item.rect.midY)
        } else if item.role == "disc" {
            Circle().fill(on == true ? paint(Tone.white) : .clear)
                .overlay { if on == true { Image("icon_yes").resizable().foregroundStyle(paint(Tone.blue)).frame(width: 26, height: 26) } else { Circle().strokeBorder(paint(Tone.line), lineWidth: 3) } }
                .frame(width: item.w, height: item.h).position(x: item.rect.midX, y: item.rect.midY)
        } else if id == 61, item.key == "自己写", item.h == 3 {
            if on != true { shape.fill(paint(item.fill)).frame(width: item.w, height: item.h).position(x: item.rect.midX, y: item.rect.midY) }
        } else {
            let look = look(item, on)
            ZStack {
                if let glow = item.glow {
                    shape.inset(by: -glow.spread).fill(paint(glow.colour)).offset(y: glow.y).blur(radius: glow.blur / 2)
                }
                ForEach((item.under ?? []).indices, id: \.self) { i in
                    let plate = item.under![i]
                    shape.inset(by: -plate.spread).fill(paint(plate.colour)).offset(y: plate.y)
                }
                if let ring = look.ring { RoundedRectangle(cornerRadius: (item.radius ?? 0) + ring.width, style: .circular).fill(paint(ring.colour)).padding(-ring.width) }
                if let drop = look.drop { shape.fill(paint(drop)).offset(y: 4) }
                shape.fill(paint(item.skies?[SolarTerm.index(on: date)] ?? look.fill))
                if let edge = look.edge { shape.strokeBorder(paint(edge.colour), lineWidth: edge.width) }
                if let inset = look.inset { shape.inset(by: inset).strokeBorder(.white.opacity(0.5), lineWidth: 1.5) }
            }
            .opacity(faded(item))
            .frame(width: item.w, height: item.h)
            .position(x: item.rect.midX, y: item.rect.midY)
            .mask {
                // A coloured half of a card keeps to the card's round corners.
                if let clip = item.clip {
                    RoundedRectangle(cornerRadius: clip.radius ?? 0, style: .circular).frame(width: clip.w, height: clip.h)
                        .position(x: clip.x + clip.w / 2, y: clip.y + clip.h / 2)
                } else { Rectangle().padding(-1000) }
            }
            if on == true, item.button == true, [40, 43, 46, 61].contains(id) {
                check.position(x: item.rect.maxX - 31, y: item.rect.midY)
            }
        }
    }

    private var check: some View { Image("icon_yes").resizable().foregroundStyle(.white).frame(width: 30, height: 30).accessibilityHidden(true) }

    private typealias Look = (fill: String?, edge: (colour: String, width: CGFloat)?, inset: CGFloat?, drop: String?, ring: (colour: String, width: CGFloat)?)
    private func look(_ item: WindowItem, _ on: Bool?) -> Look {
        let edge = item.edge.map { (colour: $0, width: item.stroke ?? 0) }
        if ready(item) { return (Tone.blue, nil, 5, Tone.deep, nil) }
        if waiting(item) { return ("#D9DDDC", nil, nil, nil, nil) }
        if forward(item) { return (item.fill, (Tone.blue, item.stroke ?? 0), nil, nil, nil) }
        if item.role == "digit" { return (item.fill, (words[item.index ?? 0]?.isEmpty == false ? Tone.blue : Tone.line, 3), nil, nil, nil) }
        if id == 73, item.button == true, item.edge != nil, item.style != "b1" {
            return (item.fill, (selected.contains(item.key ?? "") ? Tone.blue : Tone.line, selected.contains(item.key ?? "") ? 3 : 2), nil, nil, nil)
        }
        guard let on, item.button == true else {
            return (item.fill, edge, item.inner?.inset, item.drop?.colour, item.ring.map { ($0.colour, $0.width) })
        }
        switch id {
        case 4: return (on ? "#F7E4B6" : "#DDE8EA", nil, nil, nil, on ? (Tone.blue, 6) : ("#A9B9C6", 1.5))
        case 62: return (on ? Tone.blue : Tone.paper, (Tone.blue, 4), nil, nil, nil)
        case 77, 83: return on ? (Tone.blue, nil, nil, nil, nil) : (Tone.paper, (Tone.blue, 3), nil, nil, nil)
        default: return on ? (Tone.blue, nil, 4, nil, nil) : (Tone.paper, (Tone.line, se ? 2.5 : 7 / 3), nil, nil, nil)
        }
    }

    // MARK: Pictures

    private func asset(_ name: String) -> String {
        let term = String(format: "%02d", SolarTerm.index(on: date))
        let month = TrainingLog.mondayCalendar.component(.month, from: date)
        if name == "pose" { return "window_\(who)_\(pose ?? "sit")" }
        var value = name.replacingOccurrences(of: "<TT>", with: term)
            .replacingOccurrences(of: "seal_term_23", with: "seal_term_" + term)
            .replacingOccurrences(of: "<n>", with: String(min(12, max(1, count))))
            .replacingOccurrences(of: "<who>", with: who)
            .replacingOccurrences(of: "<helper>", with: who == "yue" ? "qiang" : "yue")
            .replacingOccurrences(of: "prop_sit_min", with: "prop_sit_" + who)
            .replacingOccurrences(of: "face_min_row", with: "face_" + who + "_row")
        if name.hasPrefix("word_month") || name.hasPrefix("word_slip") { value = name.replacingOccurrences(of: "12", with: String(format: "%02d", month)) }
        if name.hasPrefix("word_morning") {
            let time = ["上午好": "morning", "中午好": "noon", "下午好": "afternoon"][HomeView.greeting(date)] ?? "evening"
            value = name.replacingOccurrences(of: "morning", with: time)
        }
        return value
    }

    private func spoken(_ name: String) -> String? {
        if name.hasPrefix("word_morning") { return HomeView.greeting(date) }
        if name.hasPrefix("word_rest") { return "歇一歇" }
        if name.hasPrefix("word_month") { return "\(TrainingLog.mondayCalendar.component(.month, from: date)) 月" }
        return name.hasPrefix("seal_term") ? SolarTerm.line(date) : nil
    }

    @ViewBuilder private func picture(_ item: WindowItem, _ layout: WindowLayout) -> some View {
        let name = item.name!
        let red = name.hasPrefix("today_") || name.hasPrefix("scroll_today") || (name.hasPrefix("seal_term") && id != 13)
        if item.role == "check" || (name.hasPrefix("seal_term") && (curtain ?? 7) < 7) || (red && trained == false) || (name.hasPrefix("cloth") && curtain != nil) {
            EmptyView()
        } else if name.hasPrefix("drape_") {
            Drape(name: name, side: item.rect, page: width)
        } else if name.hasPrefix("word_") {
            // Months and greetings differ in width, so each keeps its own size and stays centred, or starts at the left edge.
            let lead = name.hasPrefix("word_morning")
            Color.clear.frame(width: 0, height: 0)
                .overlay(alignment: lead ? .leading : .center) { Image(asset(name)).foregroundStyle(paint(item.colour)).fixedSize() }
                .position(x: lead ? item.x : item.rect.midX, y: item.rect.midY)
                .accessibilityLabel(spoken(name) ?? "").accessibilityHidden(spoken(name) == nil)
        } else if id == 44, name.hasPrefix("seal_term"), !reduce {
            SealPress(term: asset(name)).frame(width: item.w, height: item.h)
                .rotationEffect(.degrees(item.rotate ?? 0)).position(x: item.rect.midX, y: item.rect.midY)
                .accessibilityLabel(SolarTerm.line(date))
        } else {
            let amount = item.grow.map { grown in height ?? grown } ?? 1
            let on = chosen(item)
            let tint = forward(item) ? Tone.blue : on.map { $0 ? Tone.white : Tone.blue } ?? item.colour
            let image = WindowPicture.image(asset(name)).resizable().foregroundStyle(paint(name.hasPrefix("icon_") ? tint : item.colour))
                .frame(width: item.w, height: item.h)
                .rotationEffect(.degrees(item.rotate ?? 0))
                .offset(x: nudge(item, layout) + slide(item, layout), y: item.grow == nil ? 0 : item.h * 0.52 * (1 - amount))
                .opacity(amount > 0 ? faded(item) : 0)
            Group {
                if name == "pose" {
                    // With Reduce Motion one still picture fades into the next. Otherwise the frames play as they come.
                    ZStack { image.id(reduce ? pose : nil).transition(.opacity) }
                        .animation(reduce ? .easeInOut(duration: 0.25) : nil, value: pose)
                        .position(x: item.rect.midX, y: item.rect.midY)
                } else if let clip = item.clip {
                    image.position(x: item.rect.midX - clip.x, y: item.rect.midY - clip.y)
                        .frame(width: clip.w, height: clip.h)
                        .background(name.contains("_row") && name.hasPrefix("face_") ? paint("#F7E4B6") : .clear)
                        .clipShape(RoundedRectangle(cornerRadius: clip.radius ?? 0, style: .circular))
                        .position(x: clip.x + clip.w / 2, y: clip.y + clip.h / 2)
                } else { image.position(x: item.rect.midX, y: item.rect.midY) }
            }
            .accessibilityLabel(spoken(name) ?? "").accessibilityHidden(spoken(name) == nil)
            // Over the frame, because the cloth hides the middle bar.
            if name.hasPrefix("pane_frame"), let curtain, curtain < 7, let view = pane(of: item, layout) {
                Image(cloth(curtain)).resizable().frame(width: view.w, height: view.h).position(x: view.rect.midX, y: view.rect.midY)
            }
        }
    }

    private func pane(of frame: WindowItem, _ layout: WindowLayout) -> WindowItem? {
        layout.items.first { ($0.name?.hasPrefix("view_pane") == true || $0.name?.hasPrefix("cloth") == true) && frame.rect.contains($0.rect) }
    }
    private func cloth(_ frame: Int) -> String {
        frame == 0 ? (se ? "cloth_327x124_se" : "cloth_345x172") : se ? "cloth_327x124_\(frame)_se" : "cloth_345x172_\(frame)"
    }

    // MARK: Words

    private func font(_ item: WindowItem) -> String {
        item.din == true ? "DINAlternate-Bold" : (item.weight ?? 400) >= 600 ? "PingFangSC-Semibold" : item.weight == 500 ? "PingFangSC-Medium" : "PingFangSC-Regular"
    }
    private func measure(_ text: String, _ item: WindowItem) -> CGFloat {
        guard let font = UIFont(name: font(item), size: item.size ?? 24) else { return 0 }
        return (text as NSString).size(withAttributes: [.font: font]).width
    }
    private func title(_ item: WindowItem) -> String { waiting(item) ? Self.chooseFirst : words[item.index ?? -1] ?? item.text ?? "" }
    private func grown(_ item: WindowItem) -> CGFloat {
        words[item.index ?? -1].map { $0 == item.text ? 0 : measure($0, item) - item.w } ?? 0
    }

    /// An icon and its words are centred together, so both move when the words change length.
    private func slide(_ item: WindowItem, _ layout: WindowLayout) -> CGFloat {
        guard let key = item.key, let frame = layout.items.first(where: { $0.button == true && $0.key == key }),
              let label = layout.items.first(where: { $0.key == key && $0.text != nil }),
              let icon = layout.items.first(where: { $0.key == key && $0.name?.hasPrefix("icon_") == true }),
              abs((icon.x + label.rect.maxX) / 2 - frame.rect.midX) < 3 else { return 0 }
        return -grown(label) / 2
    }

    @ViewBuilder private func text(_ item: WindowItem, _ layout: WindowLayout) -> some View {
        let lines = item.lines ?? []
        let title = title(item)
        let same = title == item.text
        let on = chosen(item)
        let colour: String? = ready(item) ? Tone.white : waiting(item) ? "#48566B" : forward(item) ? Tone.blue
            : on.map { $0 ? Tone.white : [62, 77, 83].contains(id) ? Tone.blue : Tone.ink } ?? item.colour
        let parts = title.components(separatedBy: "\n")
        let first = lines[0], step = item.step ?? 30
        let box = item.box ?? [0, width]
        let middle = first.x + first.w / 2
        let anchor: HorizontalAlignment = item.align == "right" ? .trailing
            : item.align == "center" && !(on != nil && [40, 43, 46, 61].contains(id)) ? .center
            // A label whose box is only as wide as its words grows to the right.
            : item.key == nil && item.din != true && item.align == "start" && abs(box[1] - item.w) < 2 && (first.x < 24 || item.after != nil) ? .leading
            : abs(middle - width / 2) < 1.5 || abs(middle - box[0] - box[1] / 2) < 1 ? .center : .leading
        // "42": the tick stands behind the words, and the pair stays in the middle of the tile.
        let tile = id == 42 && on != nil ? layout.items.first { $0.button == true && $0.key == item.key } : nil
        let widest = parts.map { measure($0, item) }.max() ?? 0
        let x: CGFloat = tile.map { $0.rect.midX - (on == true ? 19 : 0) } ?? (anchor == .trailing ? box[0] + box[1] : anchor == .center ? middle : first.x)
            + nudge(item, layout) + slide(item, layout) + count(item, layout) + follow(item, layout)
        let room = same ? CGFloat.infinity : limit(item, x, anchor, layout)
        // The preview has a smaller line of type, aligned above the same pause button.
        let preview = watchPreview && item.index == 0
        let size = item.size ?? 24
        let target: CGFloat = preview ? (se ? 42 : 50) : size
        let scale = min(target / size, widest > room ? room / widest : 1)
        let baseline = first.baseline + (size - target) * 0.25
        ForEach(parts.indices, id: \.self) { i in
            let exact = same && lines.indices.contains(i) && anchor == .center && tile == nil
            Color.clear.frame(width: 0, height: 0)
                .overlay(alignment: Alignment(horizontal: anchor, vertical: .firstTextBaseline)) {
                    Text(verbatim: parts[i]).font(.custom(font(item), fixedSize: (item.size ?? 24) * scale)).kerning(item.kern ?? 0)
                        .foregroundStyle(paint(colour)).lineLimit(1).fixedSize()
                        .accessibilityLabel(spokenSeconds(item) ?? parts[i])
                        // The words on a button are read by the button itself, once.
                        .accessibilityHidden(secondsLeft != nil && item.text == "秒" || onButton(item, layout))
                }
                .position(x: exact ? x + lines[i].x + lines[i].w / 2 - middle : same && lines.indices.contains(i) && anchor == .leading ? x + lines[i].x - first.x : x,
                          y: same && lines.indices.contains(i) ? lines[i].baseline
                            : baseline + (CGFloat(lines.count - parts.count) / 2 + CGFloat(i)) * step)
                .opacity(faded(item))
        }
        if tile != nil, on == true { check.position(x: x + widest / 2 + 23, y: item.rect.midY) }
    }

    private func onButton(_ item: WindowItem, _ layout: WindowLayout) -> Bool {
        guard let key = item.key else { return false }
        return layout.items.contains { $0.button == true && $0.key == key }
    }
    private func spokenSeconds(_ item: WindowItem) -> String? { item.din == true ? secondsLeft.map { "还剩 \($0) 秒" } : nil }

    /// "第 3 次": the two characters make room for a wider number.
    private func count(_ item: WindowItem, _ layout: WindowLayout) -> CGFloat {
        guard (22...29).contains(id), item.text == "第" || item.text == "次",
              let number = layout.items.first(where: { $0.din == true }) else { return 0 }
        return (item.text == "第" ? -1 : 1) * grown(number) / 2
    }
    private func follow(_ item: WindowItem, _ layout: WindowLayout) -> CGFloat {
        guard item.after != nil, let before = layout.items.first(where: { $0.index == (item.index ?? 0) - 1 && $0.text != nil }) else { return 0 }
        return grown(before)
    }
    /// How wide new words may be before they shrink: up to the next thing on the same line, or the page margin.
    private func limit(_ item: WindowItem, _ x: CGFloat, _ anchor: HorizontalAlignment, _ layout: WindowLayout) -> CGFloat {
        let frame = item.key.flatMap { key in layout.items.first { $0.button == true && $0.key == key }?.rect.insetBy(dx: 10, dy: 0) }
        let left = frame?.minX ?? 20, right = frame?.maxX ?? width - 20
        if anchor == .center { return 2 * min(x - left, right - x) }
        if anchor == .trailing { return x - left - 120 }
        let next = layout.items.filter { $0.x > item.x + 1 && $0.key == item.key && $0.rect.minY < item.rect.maxY - 6 && $0.rect.maxY > item.rect.minY + 6 && ($0.text != nil || $0.button == true || $0.name?.hasPrefix("icon") == true) }
        return min(right, (next.map(\.x).min() ?? .infinity) - 8) - x
    }
}

/// One side of the welcome curtain. It starts as folds side by side across half the page and gathers at the edge.
private struct Drape: View {
    let name: String
    let side: CGRect
    let page: CGFloat
    @State private var open: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce

    init(name: String, side: CGRect, page: CGFloat) {
        self.name = name
        self.side = side
        self.page = page
        #if DEBUG
        _open = State(initialValue: Demo.touring)
        #else
        _open = State(initialValue: false)
        #endif
    }

    var body: some View {
        let folds = Int((page / 2 / side.width).rounded(.up))
        let inward: CGFloat = side.midX < page / 2 ? 1 : -1
        ZStack {
            // The outermost fold is the one the design shows, so it is drawn last.
            ForEach((0..<folds).reversed(), id: \.self) { i in
                Image(name).resizable().frame(width: side.width, height: side.height)
                    .offset(x: open || reduce ? 0 : inward * side.width * CGFloat(i))
            }
        }
        .position(x: side.midX, y: side.midY)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduce else { open = true; return }
            withAnimation(.easeInOut(duration: 1.2)) { open = true }
        }
    }
}

/// The seal comes down once and the ink spreads. Timings are "sealPress" in the round 25 marks.json.
private struct SealPress: View {
    let term: String
    @State private var scale: CGFloat = 1.28
    @State private var shown = false
    @State private var ink = 0
    private static let hold = [30, 35, 40, 45, 55, 65, 80]

    var body: some View {
        Image(term).resizable().mask { Image("seal_ink_\(ink)").resizable() }
            .scaleEffect(scale).opacity(shown ? 1 : 0)
            .task {
                #if DEBUG
                if Demo.touring { (scale, shown, ink) = (1, true, 7); return }
                #endif
                withAnimation(.easeIn(duration: 0.14)) { scale = 0.97; shown = true }
                try? await Task.sleep(for: .milliseconds(140))
                withAnimation(.easeOut(duration: 0.09)) { scale = 1 }
                for (frame, time) in Self.hold.enumerated() {
                    try? await Task.sleep(for: .milliseconds(time))
                    ink = frame + 1
                }
            }
    }
}

struct WindowPage: View {
    let id: Int
    var who = "min"
    var date = Today.now
    var words: [Int: String] = [:]
    var selected: Set<String> = []
    var growth: CGFloat?
    var pose: String?
    var count = 1
    var log: TrainingLog?
    var board: MemberBoard?
    var invitation: Invite?
    var disabled: Set<String> = []
    var hides: (WindowItem) -> Bool = { _ in false }
    /// Moves everything up while a keyboard is open.
    var lift: CGFloat = 0
    /// Live controls on top of the page, in the design's coordinates.
    var controls: AnyView?
    var pulse: Double?
    var watchPreview = false
    var secondsLeft: Int?
    var tap: (String) -> Void
    @Environment(\.dynamicTypeSize) private var type

    /// Nil where the picture does not depend on it.
    private var trained: Bool? {
        if let board { return board.day(board.now) == .trained }
        if id == 13 { return growth != 0 }
        return log.map { $0.trained(on: Today.now) && $0.calendar.isDate(date, equalTo: Today.now, toGranularity: .month) }
    }

    var body: some View {
        #if DEBUG
        let _ = Demo.register(tap)
        #endif
        if LargeTextPage.pages.contains(id), type >= .xLarge {
            LargeTextPage(id: id, who: who, date: date, words: words, selected: selected, disabled: disabled, growth: growth, tap: tap)
        } else if let pinned = pinned {
            pinnedPage(pinned)
        } else {
            WindowStage(id: id) { se in
                Group { contents(se) }.offset(y: -lift)
            }
        }
    }

    // MARK: Small phones without a small design

    /// The main button of 73 and 74. On a small phone it stays at the bottom and everything else scrolls above it.
    private var pinned: WindowItem? {
        let screen = UIScreen.main.bounds
        guard screen.height / screen.width < 1.95, [73, 74].contains(id) else { return nil }
        return WindowLayout.of(id, false).items.filter { $0.button == true && $0.w > 300 }.max { $0.y < $1.y }
    }

    private func pinnedPage(_ button: WindowItem) -> some View {
        GeometryReader { geo in
            let scale = geo.size.width / 393
            let band = (button.y - 14)..<(button.y + button.h + 20)
            // 73 starts higher, so the button does not cut off the second field.
            let rise: CGFloat = id == 73 ? 36 : 0
            let last = (WindowLayout.of(id, false).items.filter { $0.key != button.key }.map(\.rect.maxY).max() ?? 0) - rise
            VStack(spacing: 0) {
                ScrollView {
                    ZStack(alignment: .topLeading) { contents(false, except: button.key) }
                        .frame(width: 393, height: last + 16, alignment: .topLeading)
                        .offset(y: -lift - rise).clipped()
                        .scaleEffect(scale, anchor: .topLeading)
                        .frame(width: geo.size.width, height: (last + 16) * scale, alignment: .topLeading)
                }
                ZStack(alignment: .topLeading) {
                    WindowArt(id: id, se: false, words: words, disabled: disabled, band: band)
                    tapArea(button, WindowLayout.of(id, false)).position(x: button.rect.midX, y: button.rect.midY - band.lowerBound)
                }
                .frame(width: 393, height: band.upperBound - band.lowerBound, alignment: .topLeading)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: geo.size.width, height: (band.upperBound - band.lowerBound) * scale, alignment: .topLeading)
            }
        }
        .background(paint(WindowLayout.of(id, false).bg)).ignoresSafeArea()
    }

    @ViewBuilder private func contents(_ se: Bool, except: String? = nil) -> some View {
            let layout = WindowLayout.of(id, se)
            WindowArt(id: id, se: se, who: who, date: date, words: words, selected: selected, disabled: disabled, growth: growth,
                      pose: pose, count: count, trained: trained, hides: { hides($0) || (except != nil && $0.key == except) }, pulse:pulse, watchPreview:watchPreview, secondsLeft:secondsLeft)
                .accessibilityElement(children: .contain)
            if let month = layout.cal {
                if let log { MonthGrid(month: month, days: log.days, calendar: log.calendar, date: date) }
                if let board { MonthGrid(month: month, days: board.days, calendar: board.calendar, date: date) }
            }
            if let invitation, let code = InviteView.qr(invitation.url.absoluteString) {
                Image(uiImage: code).renderingMode(.template).resizable().interpolation(.none).foregroundStyle(paint(Tone.ink))
                    .frame(width: 197, height: 197).position(x: 196.5, y: 319).accessibilityLabel("邀请二维码")
            }
            let buttons = layout.items.filter { $0.button == true && !hides($0) && (except == nil || $0.key != except) }
            ForEach(buttons.indices, id: \.self) { i in
                tapArea(buttons[i], layout).position(x: buttons[i].rect.midX, y: buttons[i].rect.midY)
            }
            controls
    }

    private func tapArea(_ button: WindowItem, _ layout: WindowLayout) -> some View {
        let key = button.key!
        let area = Color.clear.frame(width: button.w, height: button.h).contentShape(Rectangle())
        return Group {
            if let invitation, key.hasPrefix("不在身边") { ShareLink(item: invitation.url) { area } } else {
                Button { tap(key) } label: { area }
            }
        }
        .buttonStyle(PressShade(radius: button.radius ?? 12))
        .accessibilityLabel(WindowArt.waits(id, key, disabled) ? WindowArt.chooseFirst : label(key, button.rect, layout))
        .accessibilityIdentifier(key == "开始练" ? "start" : key)
        .accessibilityAddTraits(selected.contains(key) ? .isSelected : [])
        .disabled(disabled.contains(key))
    }

    private func label(_ key: String, _ rect: CGRect, _ layout: WindowLayout) -> String {
        if let companion = Companion(rawValue: key) { return companion.look }
        let labels = layout.items.compactMap { item -> String? in
            guard item.text != nil, rect.contains(CGPoint(x: item.rect.midX, y: item.rect.midY)) else { return nil }
            return words[item.index ?? -1] ?? item.text
        }
        return labels.isEmpty ? key : labels.joined(separator: "，").replacingOccurrences(of: "\n", with: "，")
    }
}

/// The page is a picture, so a pressed button darkens slightly to answer the finger.
struct PressShade: ButtonStyle {
    let radius: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(Color.black.opacity(configuration.isPressed ? 0.12 : 0), in: RoundedRectangle(cornerRadius: radius))
    }
}

private struct MonthGrid: View {
    let month: WindowLayout.Month
    let days: Set<Date>
    let calendar: Calendar
    let date: Date

    var body: some View {
        let weeks = CalendarView.weeks(of: date, calendar: calendar)
        let today = calendar.startOfDay(for: Today.now)
        ForEach(weeks.indices, id: \.self) { row in
            ForEach(0..<7, id: \.self) { column in
                if let day = weeks[row][column] {
                    let number = calendar.component(.day, from: day)
                    let x = month.x0 + CGFloat(column) * month.dx, base = month.base + CGFloat(row) * month.dy
                    if days.contains(calendar.startOfDay(for: day)), let name = month.name, let size = month.seal {
                        Image(name.replacingOccurrences(of: "<d>", with: "\(number)").replacingOccurrences(of: "<s>", with: day == today ? "today" : "past"))
                            .resizable().frame(width: size, height: size).position(x: x + (month.sx ?? 0), y: base + (month.sy ?? 0))
                            .accessibilityLabel("\(number) 日，" + (day == today ? "今天，" : "") + "练过")
                    } else {
                        Color.clear.frame(width: 0, height: 0)
                            .overlay(alignment: Alignment(horizontal: .center, vertical: .firstTextBaseline)) {
                                Text("\(number)").font(.custom("PingFangSC-Regular", fixedSize: month.size))
                                    .foregroundStyle(paint(day > today ? month.future : Tone.ink)).fixedSize()
                            }
                            .position(x: x, y: base)
                            .accessibilityLabel("\(number) 日" + (day == today ? "，今天" : ""))
                    }
                }
            }
        }
    }
}

enum WindowPicture {
    static func image(_ name:String) -> Image {
        if name.hasPrefix("scene_") || ["_calm", "_fetch", "_putdown"].contains(where: name.hasSuffix), let path = Bundle.main.path(forResource:name,ofType:"png"), let picture = UIImage(contentsOfFile:path) {
            return Image(uiImage:picture).renderingMode(.original)
        }
        return Image(name)
    }
}
