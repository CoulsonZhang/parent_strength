import SwiftData
import SwiftUI

struct HomeView: View {
    let person: Person
    let role: Person.Role
    let start: () -> Void
    let openCalendar: () -> Void
    let openFamily: () -> Void

    var body: some View {
        Page { _ in
            VStack(spacing: 24) {
                Text(person.characterID == "tree" ? "🌳" : "☀️").font(.system(size: 76))
                Heading("\(person.addressPrefix)您好！")
                Text(Self.status(role, log: TrainingLog(person.sessions ?? []))).type(26, .medium)
                Button("开始练习", action: start).buttonStyle(.main(role.color))
                Button("看练习日历", action: openCalendar).buttonStyle(.second())
            }
        } footer: {
            Button("家庭圈", action: openFamily).buttonStyle(.second())
        }
    }

    static func status(_ role: Person.Role, log: TrainingLog, now: Date = .now) -> String {
        if log.trained(role, on: now) { return "\u{4eca}\u{5929}\u{7ec3}\u{8fc7}\u{4e86} \u{2713}" }
        // Another profile may train on another phone, so an empty history here is not "did not train".
        guard log.hasRecords(role) else { return "\u{70b9}\u{8fd9}\u{91cc}\u{5f00}\u{59cb}" }
        let count = log.count(role, in: .weekOfYear, of: now)
        return count == 0 ? "\u{8fd9}\u{5468}\u{8fd8}\u{6ca1}\u{7ec3}" : "\u{8fd9}\u{5468}\u{7ec3}\u{4e86} \(count) \u{6b21}"
    }
}
