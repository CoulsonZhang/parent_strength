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
                    Text("\u{4eca}\u{5929}\u{8c01}\u{6765}\u{7ec3}\u{ff1f}").type(34, .bold).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 4)
                    Button(action: openFamily) {
                        Text("\u{5bb6}\u{4eba}\u{67e5}\u{770b}")
                            .type(20, .medium, cap: 28)
                            .modifier(SoftText())
                            .fixedSize(horizontal: true, vertical: false)
                            .frame(minWidth: 88, minHeight: 60, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                }
                ForEach(Person.Role.allCases, id: \.self) { role in
                    personButton(role, log: log, height: min(260, max(170, (height - 60 - 32) / 2)))
                }
            }
        } footer: {
            Button("\u{770b}\u{7ec3}\u{4e60}\u{65e5}\u{5386}", action: openCalendar).buttonStyle(.second())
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
        .accessibilityLabel("\(role.title)\u{ff0c}\(status)")
    }

    static func status(_ role: Person.Role, log: TrainingLog, now: Date = .now) -> String {
        if log.trained(role, on: now) { return "\u{4eca}\u{5929}\u{7ec3}\u{8fc7}\u{4e86} \u{2713}" }
        // Another profile may train on another phone, so an empty history here is not "did not train".
        guard log.hasRecords(role) else { return "\u{70b9}\u{8fd9}\u{91cc}\u{5f00}\u{59cb}" }
        let count = log.count(role, in: .weekOfYear, of: now)
        return count == 0 ? "\u{8fd9}\u{5468}\u{8fd8}\u{6ca1}\u{7ec3}" : "\u{8fd9}\u{5468}\u{7ec3}\u{4e86} \(count) \u{6b21}"
    }
}
