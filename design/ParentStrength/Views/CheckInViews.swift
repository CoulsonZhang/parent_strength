import SwiftData
import SwiftUI

/// Three questions about a workout that is already saved.
struct CheckInView: View {
    let session: WorkoutSession
    let role: Person.Role
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @State private var step = 1
    @State private var difficulty: CheckIn.Difficulty?
    @State private var discomforts: Set<CheckIn.Discomfort> = []
    @State private var completion: CheckIn.Completion
    @State private var remindToChoose = false
    @State private var showDizzyAdvice = false
    @State private var saveFailed = false

    init(session: WorkoutSession, role: Person.Role, suggested: CheckIn.Completion, done: @escaping () -> Void) {
        self.session = session
        self.role = role
        self.done = done
        _completion = State(initialValue: suggested)
    }

    var body: some View {
        Group {
            if showDizzyAdvice {
                MessagePage(title: "先坐下歇着，别急着走动", text: "一直晕就告诉家人，去看医生。") {
                    Button("知道了") { showDizzyAdvice = false; step = 3 }.buttonStyle(.main(role.color))
                }
            } else {
                question
            }
        }
        .id(showDizzyAdvice ? 0 : step)
        .modifier(TapGuard())
        .id(showDizzyAdvice ? 0 : step)
    }

    private var question: some View {
        Page(back: step > 1 ? { step -= 1; remindToChoose = false } : nil, trailing: role) { _ in
            VStack(spacing: 16) {
                switch step {
                case 1:
                    Heading("今天练得累不累？")
                    choice("轻松", difficulty == .easy) { difficulty = .easy }
                    choice("适中", difficulty == .moderate) { difficulty = .moderate }
                    choice("偏难", difficulty == .challenging) { difficulty = .challenging }
                    choice("太难", difficulty == .tooHard) { difficulty = .tooHard }
                case 2:
                    Heading("有没有哪里不舒服？")
                    symptom("没有", .none)
                    HStack(spacing: 16) { symptom("膝盖", .knee); symptom("腰", .lowerBack) }
                    HStack(spacing: 16) { symptom("肩膀", .shoulder); symptom("头晕", .dizziness) }
                    symptom("其他地方", .other)
                default:
                    Heading("今天做了多少？")
                    choice("全部做完", completion == .full) { completion = .full }
                    choice("做了大半", completion == .partial) { completion = .partial }
                    choice("做了一点", completion == .stopped) { completion = .stopped }
                }
            }
            .padding(.top, 4)
        } footer: {
            if remindToChoose { Text("请先选一个").type(24, .semibold).foregroundStyle(Color.warning) }
            if saveFailed { Text("还没记好，请再点一次").type(24, .semibold).foregroundStyle(Color.warning) }
            Button(saveFailed ? "再试一次" : step == 3 ? "完成" : "下一步", action: next)
                .buttonStyle(BigButton(kind: answered ? .filled(role.color) : .inactive))
        }
    }

    private var answered: Bool {
        switch step {
        case 1: difficulty != nil
        case 2: !discomforts.isEmpty
        default: true
        }
    }

    private func next() {
        guard answered else { remindToChoose = true; return }
        remindToChoose = false
        switch step {
        case 1: step = 2
        case 2:
            // Saved here too, so walking away before question 3 keeps the symptoms.
            guard save() else { return }
            if discomforts.contains(.dizziness) { showDizzyAdvice = true } else { step = 3 }
        default: if save() { done() }
        }
    }

    private func save() -> Bool {
        guard let difficulty else { return false }
        if let checkIn = session.checkIn {
            checkIn.difficulty = difficulty
            checkIn.discomforts = discomforts
            checkIn.completion = completion
            checkIn.recordedAt = .now
        } else {
            session.checkIn = CheckIn(difficulty: difficulty, discomforts: discomforts, completion: completion)
        }
        do { try context.save(); saveFailed = false } catch { saveFailed = true }
        return !saveFailed
    }

    private func symptom(_ title: String, _ value: CheckIn.Discomfort) -> some View {
        choice(title, discomforts.contains(value)) {
            discomforts = Self.toggled(value, in: discomforts)
        }
    }

    /// "没有" and the symptoms exclude each other.
    static func toggled(_ value: CheckIn.Discomfort, in chosen: Set<CheckIn.Discomfort>) -> Set<CheckIn.Discomfort> {
        if value == .none { return chosen == [.none] ? [] : [.none] }
        return chosen.subtracting([.none]).symmetricDifference([value])
    }

    private func choice(_ title: String, _ selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            remindToChoose = false
        } label: {
            HStack(spacing: 8) {
                if selected { Image(systemName: "checkmark").font(.system(size: 24, weight: .heavy)) }
                Text(title)
            }
        }
        .buttonStyle(BigButton(kind: selected ? .selected(role) : .outline, height: 64, size: 28))
        .accessibilityLabel(title)
        .accessibilityValue(selected ? "已选中" : "")
    }
}

struct CompletionView: View {
    let session: WorkoutSession
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @Query private var sessions: [WorkoutSession]
    @State private var saveFailed = false

    var body: some View {
        let role = session.person.flatMap { Person.Role(rawValue: $0.roleKey) } ?? .father
        let symptoms = session.checkIn?.discomforts.subtracting([.none, .dizziness]) ?? []
        let count = TrainingLog(sessions).count(role, in: .month, of: session.startedAt)
        Page { _ in
            VStack(spacing: 20) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 96))
                    .foregroundStyle(role.color)
                    .accessibilityHidden(true)
                Text(session.endReason == .completed ? "\(role.title)，今天练完了！" : "\(role.title)，今天辛苦了！")
                    .type(34, .bold)
                    .accessibilityAddTraits(.isHeader)
                Text("这个月练了 \(count) 次").type(28, .semibold)
                if !symptoms.isEmpty { Note("下次动作放轻一点。还疼就先别练，问问医生。") }
                if saveFailed { Text("还没改好，请再点一次").type(24, .semibold).foregroundStyle(Color.warning) }
            }
            .multilineTextAlignment(.center)
            .padding(.top, 48)
        } footer: {
            Button("记错了，是\(role.other.title)练的") { reassign(to: role.other) }
                .buttonStyle(.second(size: 26))
                .padding(.bottom, 8)
            Button("好的", action: done).buttonStyle(.main(role.color))
        }
    }

    private func reassign(to role: Person.Role) {
        let previous = session.person
        session.person = Person.find(role, in: context)
        do {
            try context.save()
            saveFailed = false
        } catch {
            session.person = previous
            saveFailed = true
        }
    }
}
