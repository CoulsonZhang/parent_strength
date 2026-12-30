import SwiftUI

// Shared pieces for the family windows. Sizes are the v22 points on a 393 pt wide screen.

private struct WindowText: ViewModifier {
    let size: CGFloat
    let bold: Bool
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content.font(.custom(bold ? "PingFangSC-Semibold" : "PingFangSC-Regular", fixedSize: size * min(max(scale, 1), 1.5)))
    }
}

extension View {
    func windowText(_ size: CGFloat, bold: Bool = false) -> some View { modifier(WindowText(size: size, bold: bold)) }
}

/// Lays content out at the design width and scales it to the phone. The height follows the phone, so lists can scroll.
struct FamilyCanvas<Content: View>: View {
    /// `small` is a phone with a home button, where the status bar is shorter.
    @ViewBuilder let content: (_ small: Bool) -> Content

    var body: some View {
        GeometryReader { geo in
            let scale = max(geo.size.width, 1) / 393
            let height = geo.size.height / scale
            content(height / 393 < 1.95)
                .frame(width: 393, height: height, alignment: .topLeading)
                .scaleEffect(scale, anchor: .topLeading)
        }
        .background(Color(hex: 0xE3ECED))
        .ignoresSafeArea()
    }
}

/// One person's window. A drawn curtain means nothing is shared, and it covers the middle bar too.
struct FamilyPane: View {
    let open: Bool
    let today: Bool
    let date: Date

    var body: some View {
        let term = String(format: "%02d", SolarTerm.index(on: date))
        ZStack(alignment: .topLeading) {
            if open {
                glass("view_pane_345x134_\(today ? 4 : 3)_\(term)")
                // The v22 mountain stands at 95 percent of its full height.
                if today { glass("today_pane_345x134_\(term)", drop: 109 * 0.52 * 0.05) }
            }
            Image("pane_frame_345x134").resizable()
            if open && today {
                Image("seal_term_\(term)_32").resizable().frame(width: 36, height: 58).offset(x: 22, y: 15)
            }
            if !open { glass("cloth_345x134") }
        }
        .frame(width: 355, height: 138, alignment: .topLeading)
        .accessibilityHidden(true)
    }

    private func glass(_ name: String, drop: CGFloat = 0) -> some View {
        Image(name).resizable().frame(width: 327, height: 109).offset(y: drop)
            .frame(width: 327, height: 109).clipped().offset(x: 14, y: 9)
    }
}

/// One person in the overview: their window, then who, when and how often.
struct FamilyWindowRow: View {
    let board: MemberBoard

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            FamilyPane(open: board.state == .active || board.state == .waitingFirst,
                       today: board.day(board.now) == .trained, date: board.now)
                .padding(.leading, 15)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    name
                    status.lineLimit(1).fixedSize().padding(.leading, 12).offset(y: 2.25)
                    Spacer(minLength: 12)
                    count
                    arrow
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 0) {
                        name
                        Spacer(minLength: 12)
                        count
                        arrow
                    }
                    status.fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 18)
        .frame(width: 393, alignment: .topLeading)
        .frame(minHeight: 202.5, alignment: .top)
        .foregroundStyle(Color.enamelInk)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var name: some View { Text(board.member.label).windowText(24, bold: true).lineLimit(1) }
    private var status: some View { Text(board.windowStatus).windowText(18) }
    private var count: some View { Text(board.windowCount).windowText(18).lineLimit(1).fixedSize() }
    private var arrow: some View {
        Image("icon_next").resizable().foregroundStyle(Color.enamel).frame(width: 20, height: 20)
            .padding(.leading, 3).accessibilityHidden(true)
    }
}

// MARK: Words under a window

extension MemberBoard {
    private static let months = ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二"]

    /// `status`, with a weekday instead of a date for anything in the last six days.
    var windowStatus: String {
        guard state == .active, status.hasSuffix("练过"), let last = days.max(),
              let ago = calendar.dateComponents([.day], from: last, to: calendar.startOfDay(for: now)).day, (1...6).contains(ago)
        else { return status }
        return "周\(WeekStrip.names[(calendar.component(.weekday, from: last) + 5) % 7])练过"
    }

    /// The same line with how long that day's practice took.
    var windowDetail: String {
        guard state == .active, status.hasSuffix("练过"), let last = days.max() else { return windowStatus }
        let seconds = recent.filter { $0.day(in: calendar).map(calendar.startOfDay) == last }.reduce(0) { $0 + $1.durationSeconds }
        return seconds > 0 ? "\(windowStatus)，\(max(1, seconds / 60)) 分钟" : windowStatus
    }

    var windowCount: String {
        guard state == .active else { return countText }
        if weeklyCount > 0 { return "这周 \(weeklyCount) 次" }
        if let last = weeks(2).first, last.count > 0 { return "上周 \(last.count) 次" }
        return countText
    }

    func windowMonth(_ month: Date) -> String {
        "\(Self.months[calendar.component(.month, from: month) - 1])月，练了 \(count(inMonth: month)) 次"
    }

    /// Names whoever trained today. Trouble reading, or a long silence, still comes first.
    static func windowHeadline(_ boards: [MemberBoard], failed: Bool) -> String {
        let usual = headline(boards, failed: failed)
        let active = boards.filter { $0.state == .active }
        let today = active.filter { $0.day($0.now) == .trained }
        guard !failed, (1...2).contains(today.count), !active.contains(where: { ($0.silentDays ?? 0) > 7 }) else { return usual }
        return "今天\(today.map(\.member.label).joined(separator: "和"))练过了"
    }
}
