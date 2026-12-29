import SwiftData
import SwiftUI

struct HomeView: View {
    let choose: (Person.Role) -> Void
    let openCalendar: () -> Void
    let openFamily: () -> Void
    @Query private var sessions: [WorkoutSession]

    var body: some View {
        let log = TrainingLog(sessions)
        Page { height in
            VStack(spacing: 16) {
                HStack {
                    Text("今天谁来练？").type(34, .bold).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 4)
                    Button(action: openFamily) {
                        Text("家人查看")
                            .type(20, .medium, cap: 28)
                            .modifier(SoftText())
                            .fixedSize(horizontal: true, vertical: false)
                            .frame(minWidth: 88, minHeight: 60, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                }
                ForEach([Person.Role.father, .mother], id: \.self) { role in
                    personButton(role, log: log, height: min(260, max(170, (height - 60 - 32) / 2)))
                }
            }
        } footer: {
            Button("看练习日历", action: openCalendar).buttonStyle(.second())
        }
    }

    private func personButton(_ role: Person.Role, log: TrainingLog, height: CGFloat) -> some View {
        let status = Self.status(role, log: log)
        return Button { choose(role) } label: {
            HStack(spacing: 20) {
                RoleMark(role: role, size: 40, color: .white)
                VStack(alignment: .leading, spacing: 6) {
                    Text(role.title).type(48, .bold, cap: 64)
                    Text(status).type(24, .medium, cap: 40)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
        }
        .buttonStyle(.main(role.color, height: height))
        .accessibilityLabel("\(role.title)，\(status)")
    }

    static func status(_ role: Person.Role, log: TrainingLog, now: Date = .now) -> String {
        if log.trained(role, on: now) { return "今天练过了 ✓" }
        // The other parent trains on another phone, so an empty history here is not "did not train".
        guard log.hasRecords(role) else { return "点这里开始" }
        let count = log.count(role, in: .weekOfYear, of: now)
        return count == 0 ? "这周还没练" : "这周练了 \(count) 次"
    }
}
