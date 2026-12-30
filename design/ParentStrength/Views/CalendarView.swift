import SwiftUI

struct CalendarView: View {
    let person: Person
    let back: () -> Void
    let openVideo: () -> Void
    @State private var month = Today.now

    var body: some View {
        let log = TrainingLog(person)
        let calendar = log.calendar
        let n = log.count(in:.month,of:month)
        WindowPage(id:n == 0 ? 51 : 50,date:month,words:n == 0 ? [:] : [1:"练了 \(n) 次"],count:n,log:log,disabled:calendar.isDate(month,equalTo:Today.now,toGranularity:.month) ? ["下月"] : []) { key in
            if key == "返回" { back() }
            else if let next = calendar.date(byAdding:.month,value:key == "上月" ? -1 : 1,to:month) { month = next }
        }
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
