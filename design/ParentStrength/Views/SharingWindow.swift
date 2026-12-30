import SwiftUI

/// Sizes of screen 77, from round25/placements. `s` scales the drawing to the phone's width.
struct SharingMetrics {
    let small: Bool
    let s: CGFloat

    init(screen: CGSize) {
        small = screen.height / max(screen.width, 1) < 1.95
        s = screen.width / (small ? 375 : 393)
    }

    var top: CGFloat { (small ? 24 : 67) * s }
    var titleGap: CGFloat { (small ? 4 : 14) * s }
    var titleSize: CGFloat { (small ? 30 : 36) * s }
    var titleHeight: CGFloat { (small ? 42 : 50) * s }
    var windowGap: CGFloat { (small ? 6.4 : 15) * s }
    var frame: CGSize { CGSize(width: (small ? 337 : 355) * s, height: (small ? 128 : 176) * s) }
    var glass: CGSize { CGSize(width: (small ? 309 : 327) * s, height: (small ? 99 : 147) * s) }
    var rowGap: CGFloat { (small ? 10 : 14.5) * s }
    var button: CGSize { CGSize(width: (small ? 134 : 146) * s, height: (small ? 64 : 72) * s) }
    var personGap: CGFloat { (small ? 16 : 31) * s }
}

/// What this one person sees: today's view, or a drawn curtain. The curtain hangs in front of the frame.
struct SharingWindow: View {
    let open: Bool
    let today: Bool
    let date: Date
    let metrics: SharingMetrics
    /// 0 is closed, 1 to 6 are partly drawn, 7 is fully open.
    @State private var curtain: Int
    @Environment(\.accessibilityReduceMotion) private var reduced

    init(open: Bool, today: Bool, date: Date, metrics: SharingMetrics) {
        self.open = open
        self.today = today
        self.date = date
        self.metrics = metrics
        _curtain = State(initialValue: open ? 7 : 0)
    }

    var body: some View {
        let s = metrics.s
        let glass = metrics.glass
        let term = String(format: "%02d", SolarTerm.index(on: date))
        let pane = metrics.small ? "327x124" : "345x172"
        let end = metrics.small ? "_se" : ""
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                Image("view_pane_\(pane)_4_\(term)\(end)").resizable().frame(width: glass.width, height: glass.height)
                if today {
                    Image("today_pane_\(pane)_\(term)\(end)").resizable().frame(width: glass.width, height: glass.height)
                        .offset(y: glass.height * 0.026)
                }
            }
            .frame(width: glass.width, height: glass.height, alignment: .topLeading)
            .clipped()
            .offset(x: 14 * s, y: 9 * s)
            Image("pane_frame_\(pane)\(end)").resizable().frame(width: metrics.frame.width, height: metrics.frame.height)
            if today {
                Image("seal_term_\(term)_32").resizable().frame(width: 36 * s, height: 58 * s).offset(x: 22 * s, y: 15 * s)
            }
            if curtain < 7 {
                Image("cloth_\(pane)_\(curtain)\(end)").resizable().frame(width: glass.width, height: glass.height)
                    .offset(x: 14 * s, y: 9 * s)
            }
        }
        .frame(width: metrics.frame.width, height: metrics.frame.height, alignment: .topLeading)
        .contentShape(Rectangle())
        .accessibilityHidden(true)
        .task(id: open) {
            let target = open ? 7 : 0
            if reduced { curtain = target }
            while curtain != target {
                curtain += open ? 1 : -1
                try? await Task.sleep(for: .milliseconds(45))
                if Task.isCancelled { return }
            }
        }
    }
}

/// Flat plate, as drawn on screen 77: filled when the person may look, outlined otherwise.
struct SharingPlate: ButtonStyle {
    var filled = false
    var radius: CGFloat
    var stroke: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .circular)
        configuration.label
            .foregroundStyle(filled ? Color.white : Color.enamel)
            .background(filled ? Color.enamel : Color.paper, in: shape)
            .overlay { if !filled { shape.strokeBorder(Color.enamel, lineWidth: stroke) } }
            .overlay { shape.fill(.black.opacity(configuration.isPressed ? 0.2 : 0)) }
            .contentShape(shape)
            .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in pressed ? .impact(weight: .light) : nil }
    }
}
