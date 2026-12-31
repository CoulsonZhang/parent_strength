import SwiftUI

// Pages with a variable number of rows. Every row is a slice of the designed page, so it looks the same as the design
// with the designed number of rows and scrolls with more.

/// An invisible button over a drawn one.
struct WindowTap: View {
    let rect: CGRect
    var radius: CGFloat = 12
    let label: String
    var identifier: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) { Color.clear.frame(width: rect.width, height: rect.height).contentShape(Rectangle()) }
            .buttonStyle(PressShade(radius: radius)).accessibilityLabel(label).accessibilityIdentifier(identifier ?? label)
            .position(x: rect.midX, y: rect.midY)
    }
}

extension WindowLayout {
    func button(_ prefix: String) -> WindowItem { items.first { $0.button == true && $0.key?.hasPrefix(prefix) == true }! }
    var frames: [WindowItem] { items.filter { $0.name?.hasPrefix("pane_frame") == true }.sorted { $0.y < $1.y } }
}

// MARK: 60 Settings

struct SettingsPage: View {
    struct Row { let title: String; let value: String; let action: () -> Void }
    let who: String
    /// The designed rows, in the designed order. The last one, whose phone this is, may be missing.
    let rows: [Row]
    /// Rows that appear only when they have something to do.
    let extra: [Row]
    let back: () -> Void

    var body: some View {
        #if DEBUG
        let _ = Demo.register { key in
            let title = key.components(separatedBy: "\n")[0]
            (rows + extra).first { $0.title == title }?.action()
        }
        #endif
        WindowStage(id: 60) { se in
            let layout = WindowLayout.of(60, se)
            let plate = layout.items.first { $0.glow != nil }!
            let drawn = layout.items.filter { $0.button == true && $0.w == plate.w - 6 }.sorted { $0.y < $1.y }
            let width: CGFloat = se ? 375 : 393, height: CGFloat = se ? 667 : 852
            let strip = layout.items.first { $0.w == width && $0.h < 10 }
            // The rows scroll below the blue line.
            let top: CGFloat = max(plate.y - 14, strip?.rect.maxY ?? 0)
            WindowArt(id: 60, se: se, who: who, band: 0..<top)
            let button = layout.button("返回")
            WindowTap(rect: button.rect, label: "返回", action: back)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(rows.indices, id: \.self) { i in
                        slice(layout, drawn[i], se, rows[i], words: [2 + 2 * i: rows[i].title, 3 + 2 * i: rows[i].value],
                              last: i == rows.count - 1 && extra.isEmpty)
                            // The fifth row was drawn as the last one, without a line.
                            .overlay(alignment: .bottom) { if i == drawn.count - 1, !extra.isEmpty { line } }
                    }
                    ForEach(extra.indices, id: \.self) { i in
                        slice(layout, drawn[3], se, extra[i], words: [8: extra[i].title, 9: extra[i].value], last: i == extra.count - 1)
                    }
                }
                .padding(.vertical, 3)
                .background {
                    let shape = RoundedRectangle(cornerRadius: plate.radius ?? 26, style: .circular)
                    ZStack {
                        shape.inset(by: 8).fill(Color(hex: 0x142442).opacity(0.45)).offset(y: 5).blur(radius: 6)
                        shape.fill(Color(hex: 0xFFFEFA))
                        shape.strokeBorder(Color(hex: 0x1D3F72), lineWidth: 3)
                    }
                    .padding(.horizontal, plate.x)
                }
                .padding(.top, plate.y - top).padding(.bottom, 40)
                #if DEBUG || INTERNAL
                // Clear of the bar at the bottom of the screen, which takes taps for itself.
                .padding(.bottom, 44).overlay(alignment: .bottom) { InternalVersionTag().padding(.bottom, 40) }
                #endif
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(width: width, height: height - top).offset(y: top)
        }
    }

    private var line: some View { Rectangle().fill(Color(hex: 0xC6D3D6)).frame(height: 2).padding(.horizontal, 23) }

    private func slice(_ layout: WindowLayout, _ frame: WindowItem, _ se: Bool, _ row: Row, words: [Int: String], last: Bool = false) -> some View {
        WindowArt(id: 60, se: se, who: who, words: words, hides: { $0.glow != nil || (last && $0.h == 2) }, band: frame.y..<(frame.y + frame.h))
            .overlay {
                WindowTap(rect: CGRect(x: frame.x, y: 0, width: frame.w, height: frame.h), label: row.title + "，" + row.value, identifier: row.title, action: row.action)
            }
    }
}

// MARK: 77 Who can see

struct CurtainsPage: View {
    struct Viewer: Identifiable { let id: UUID; let name: String; let open: Bool }
    let viewers: [Viewer]
    let trained: Bool
    let back: () -> Void
    let toggle: (UUID) -> Void

    var body: some View {
        WindowStage(id: 77) { se in
            let layout = WindowLayout.of(77, se)
            let frames = layout.frames
            let width: CGFloat = se ? 375 : 393, height: CGFloat = se ? 667 : 852
            let top = frames[0].y, pitch = frames[1].y - frames[0].y
            let note = layout.items.first { $0.text?.hasPrefix("点一下") == true }
            // The small phone has no room for the note.
            let end = note.map { $0.y - 4 } ?? height
            WindowArt(id: 77, se: se, words: viewers.isEmpty ? [1: "现在没有人在看"] : [:], band: 0..<top)
            WindowTap(rect: layout.button("返回").rect, label: "返回", action: back)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(viewers) { viewer in
                        CurtainRow(viewer: viewer, trained: trained, se: se, band: top..<(top + pitch), button: layout.button("能看")) { toggle(viewer.id) }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(width: width, height: end - top).offset(y: top)
            if !viewers.isEmpty, note != nil { WindowArt(id: 77, se: se, band: end..<height).offset(y: end) }
        }
    }
}

private struct CurtainRow: View {
    let viewer: CurtainsPage.Viewer
    let trained: Bool
    let se: Bool
    let band: Range<CGFloat>
    let button: WindowItem
    let toggle: () -> Void
    @State private var frame: Int?
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        WindowArt(id: 77, se: se, words: [2: viewer.name, 3: viewer.open ? "能看" : "看不到"], trained: trained,
                  curtain: frame ?? (viewer.open ? 7 : 0), band: band)
            .overlay {
                WindowTap(rect: button.rect.offsetBy(dx: 0, dy: -band.lowerBound), radius: button.radius ?? 20,
                          label: viewer.name + (viewer.open ? "能看，点一下拉上" : "看不到，点一下拉开"), action: toggle)
            }
            .task(id: viewer.open) {
                let goal = viewer.open ? 7 : 0
                guard let start = frame, start != goal, !reduce else { frame = goal; return }
                for next in stride(from: start, through: goal, by: goal > start ? 1 : -1) {
                    frame = next
                    try? await Task.sleep(for: .milliseconds(45))
                    if Task.isCancelled { return }
                }
            }
    }
}

// MARK: 70 The family's windows

struct FamilyWindows<Tools: View, Extra: View>: View {
    let headline: String
    let boards: [MemberBoard]
    let canInvite: Bool
    let open: (MemberBoard) -> Void
    let add: () -> Void
    let refresh: () async -> Void
    /// The menu behind the settings icon.
    @ViewBuilder let tools: Tools
    /// This phone's own person, below everybody else.
    @ViewBuilder let extra: Extra

    var body: some View {
        WindowStage(id: 70) { _ in
            let layout = WindowLayout.of(70, false)
            let frames = layout.frames
            let top = frames[0].y - 4, pitch = frames[1].y - frames[0].y
            let button = layout.button("添加家里人")
            let end = canInvite ? button.y - 12 : 852
            WindowArt(id: 70, se: false, words: [0: headline], band: 0..<top)
            Menu { tools } label: { Color.clear.frame(width: 60, height: 56).contentShape(Rectangle()) }
                .accessibilityLabel("设置").position(x: 359, y: 84)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(boards) { board in row(board, top, pitch) }
                    extra.padding(.horizontal, 20).padding(.bottom, 20)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .refreshable { await refresh() }
            .frame(width: 393, height: end - top).offset(y: top)
            if canInvite {
                WindowArt(id: 70, se: false, band: end..<852).offset(y: end)
                WindowTap(rect: button.rect, radius: 20, label: "添加家里人", action: add)
            }
        }
    }

    private func row(_ board: MemberBoard, _ top: CGFloat, _ pitch: CGFloat) -> some View {
        let shares = board.state == .active || board.state == .waitingFirst
        let today = board.day(board.now) == .trained
        let slot = shares ? today ? 0 : 1 : 2
        let first = 1 + slot * 3
        let from = top + CGFloat(slot) * pitch
        return WindowArt(id: 70, se: false, date: board.now, words: [first: board.member.label, first + 1: board.status, first + 2: board.countText],
                         band: from..<(from + pitch))
            .overlay {
                WindowTap(rect: CGRect(x: 14, y: 0, width: 365, height: pitch - 4),
                          label: [board.member.label, board.status, board.countText].filter { !$0.isEmpty }.joined(separator: "，")) { open(board) }
            }
    }
}
