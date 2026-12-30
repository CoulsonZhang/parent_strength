import SwiftUI

/// One person, one main button. The room shows whichever companion they picked.
struct HomeView: View {
    let person: Person
    let start: () -> Void
    let openCalendar: () -> Void
    let openSettings: () -> Void
    /// Only on a family member's own phone, where this page is a side trip.
    var openFamily: (() -> Void)?
    var now = Today.now

    var body: some View {
        let trained = TrainingLog(person).trained(on:now)
        let seal = (person.sessions ?? []).contains { Calendar.current.isDate($0.startedAt,inSameDayAs:now) && CompletionView.earnedSeal($0) }
        WindowPage(id:trained ? 13 : 10,who:person.companion.rawValue,date:now,
                   words:[1:Self.date(now)+"\n"+SolarTerm.line(now),2:trained ? "今天练过了" : line],
                   growth:trained && !seal ? 0.46 : nil,hides:{ !seal && $0.name?.hasPrefix("seal_") == true }) { key in
            switch key {
            case "日历":openCalendar()
            case "设置":openSettings()
            default:start()
            }
        }
        .overlay(alignment:.topTrailing) {
            if let openFamily {
                Button("回到家里人",action:openFamily).buttonStyle(.borderedProminent).padding()
            }
        }
    }

    private var line: String { Self.status(TrainingLog(person), now: now) }

    static func greeting(_ date: Date, calendar: Calendar = TrainingLog.mondayCalendar) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<11: "上午好"
        case 11..<13: "中午好"
        case 13..<18: "下午好"
        default: "晚上好"
        }
    }

    static func date(_ date: Date, calendar: Calendar = TrainingLog.mondayCalendar) -> String {
        let parts = calendar.dateComponents([.month, .day, .weekday], from: date)
        return "\(parts.month!) 月 \(parts.day!) 日，星期\(WeekStrip.names[(parts.weekday! + 5) % 7])"
    }

    static func status(_ log: TrainingLog, now: Date = .now) -> String {
        if log.trained(on: now) { return "今天练过了 ✓" }
        guard !log.days.isEmpty else { return "今天练第一次，慢慢来" }
        let count = log.count(in: .weekOfYear, of: now)
        return count == 0 ? "这周第一次，慢慢来" : "这周练了 \(count) 次"
    }
}
