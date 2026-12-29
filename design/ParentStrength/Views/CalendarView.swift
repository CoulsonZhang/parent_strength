import SwiftData
import SwiftUI

struct CalendarView: View {
    let back: () -> Void
    let openVideo: () -> Void
    @Query private var sessions: [WorkoutSession]
    @State private var month = Date.now

    var body: some View {
        let log = TrainingLog(sessions)
        let calendar = log.calendar
        Page(back: back) { _ in
            VStack(spacing: 8) {
                HStack(spacing: 24) {
                    ForEach(Person.Role.allCases, id: \.self) { legend($0, log) }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                monthBar(calendar)
                HStack(spacing: 0) {
                    ForEach(["\u{4e00}", "\u{4e8c}", "\u{4e09}", "\u{56db}", "\u{4e94}", "\u{516d}", "\u{65e5}"], id: \.self) {
                        Text($0).type(20, .medium, cap: 24).frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
                VStack(spacing: 0) {
                    ForEach(Array(Self.weeks(of: month, calendar: calendar).enumerated()), id: \.offset) { _, week in
                        HStack(spacing: 0) {
                            ForEach(Array(week.enumerated()), id: \.offset) { _, day in cell(day, log) }
                        }
                    }
                }
                if log.days.isEmpty {
                    Note("\u{7ec3}\u{8fc7}\u{7684}\u{65e5}\u{5b50}\u{ff0c}\u{4f1a}\u{5728}\u{8fd9}\u{91cc}\u{505a}\u{4e0a}\u{8bb0}\u{53f7}\u{3002}")
                }
            }
        } footer: {
            Button("\u{770b}\u{52a8}\u{4f5c}\u{793a}\u{8303}\u{89c6}\u{9891}", action: openVideo).buttonStyle(.second(height: 60, size: 26))
        }
    }

    private func legend(_ role: Person.Role, _ log: TrainingLog) -> some View {
        HStack(spacing: 8) {
            RoleMark(role: role, size: 22)
            // No number when this phone has no history for that person: it may live on their own phone.
            Text(log.hasRecords(role) ? "\(role.title) \(log.count(role, in: .month, of: month)) \u{6b21}" : role.title)
                .type(28, .semibold, cap: 36)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }

    private func monthBar(_ calendar: Calendar) -> some View {
        let isCurrent = calendar.isDate(month, equalTo: .now, toGranularity: .month)
        let sameYear = calendar.isDate(month, equalTo: .now, toGranularity: .year)
        let parts = calendar.dateComponents([.year, .month], from: month)
        return HStack(spacing: 16) {
            Button("\u{2039} \u{4e0a}\u{6708}") { move(-1, calendar) }
                .buttonStyle(BigButton(kind: .outline, height: 60, size: 24, cap: 26)).frame(width: 100)
            Text(sameYear ? "\(parts.month!)\u{6708}" : "\(String(parts.year!))\u{5e74}\n\(parts.month!)\u{6708}")
                .type(sameYear ? 28 : 22, .bold, cap: 32)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            Button("\u{4e0b}\u{6708} \u{203a}") { move(1, calendar) }
                .buttonStyle(BigButton(kind: isCurrent ? .inactive : .outline, height: 60, size: 24, cap: 26)).frame(width: 100)
                .disabled(isCurrent)
        }
    }

    private func move(_ value: Int, _ calendar: Calendar) {
        month = calendar.date(byAdding: .month, value: value, to: month) ?? month
    }

    @ViewBuilder
    private func cell(_ day: Date?, _ log: TrainingLog) -> some View {
        if let day {
            let trained = Person.Role.allCases.filter { log.trained($0, on: day) }
            let parts = log.calendar.dateComponents([.month, .day], from: day)
            let today = log.calendar.isDateInToday(day)
            VStack(spacing: 2) {
                Text("\(parts.day!)").type(20, today ? .bold : .medium, cap: 24)
                HStack(spacing: 3) { ForEach(trained, id: \.self) { RoleMark(role: $0) } }
                    .frame(height: 18)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .overlay {
                if today { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.ink, lineWidth: 3) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.spoken(month: parts.month!, day: parts.day!, trained: trained, today: today))
        } else {
            Color.clear.frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54).accessibilityHidden(true)
        }
    }

    private static func spoken(month: Int, day: Int, trained: [Person.Role], today: Bool) -> String {
        (["\(month) \u{6708} \(day) \u{65e5}" + (today ? "\u{ff0c}\u{4eca}\u{5929}" : "")] + trained.map { "\($0.title)\u{7ec3}\u{4e86}" }).joined(separator: "\u{ff0c}")
    }

    /// Monday-first weeks, padded with nil outside the month.
    static func weeks(of month: Date, calendar: Calendar) -> [[Date?]] {
        guard let range = calendar.dateInterval(of: .month, for: month),
              let count = calendar.range(of: .day, in: .month, for: month)?.count else { return [] }
        let lead = (calendar.component(.weekday, from: range.start) - calendar.firstWeekday + 7) % 7
        var days: [Date?] = Array(repeating: nil, count: lead)
        days += (0..<count).map { calendar.date(byAdding: .day, value: $0, to: range.start) }
        while days.count % 7 != 0 { days.append(nil) }
        return stride(from: 0, to: days.count, by: 7).map { Array(days[$0..<($0 + 7)]) }
    }
}
