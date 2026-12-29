import SwiftData
import SwiftUI

/// Three questions about a workout that is already saved.
struct CheckInView: View {
    let session: WorkoutSession
    let role: Person.Role?
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @State private var step = 1
    @State private var difficulty: CheckIn.Difficulty?
    @State private var discomforts: Set<CheckIn.Discomfort> = []
    @State private var completion: CheckIn.Completion
    @State private var remindToChoose = false
    @State private var showDizzyAdvice = false
    @State private var saveFailed = false

    init(session: WorkoutSession, role: Person.Role?, suggested: CheckIn.Completion, done: @escaping () -> Void) {
        self.session = session
        self.role = role
        self.done = done
        _completion = State(initialValue: suggested)
    }

    var body: some View {
        Group {
            if showDizzyAdvice {
                MessagePage(title: "\u{5148}\u{5750}\u{4e0b}\u{6b47}\u{7740}\u{ff0c}\u{522b}\u{6025}\u{7740}\u{8d70}\u{52a8}", text: "\u{4e00}\u{76f4}\u{6655}\u{5c31}\u{544a}\u{8bc9}\u{5bb6}\u{4eba}\u{ff0c}\u{53bb}\u{770b}\u{533b}\u{751f}\u{3002}") {
                    Button("\u{77e5}\u{9053}\u{4e86}") { showDizzyAdvice = false; step = 3 }.buttonStyle(.main(role?.color ?? .neutral))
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
                    Heading("\u{4eca}\u{5929}\u{7ec3}\u{5f97}\u{7d2f}\u{4e0d}\u{7d2f}\u{ff1f}")
                    choice("\u{8f7b}\u{677e}", difficulty == .easy) { difficulty = .easy }
                    choice("\u{9002}\u{4e2d}", difficulty == .moderate) { difficulty = .moderate }
                    choice("\u{504f}\u{96be}", difficulty == .challenging) { difficulty = .challenging }
                    choice("\u{592a}\u{96be}", difficulty == .tooHard) { difficulty = .tooHard }
                case 2:
                    Heading("\u{6709}\u{6ca1}\u{6709}\u{54ea}\u{91cc}\u{4e0d}\u{8212}\u{670d}\u{ff1f}")
                    symptom("\u{6ca1}\u{6709}", .none)
                    HStack(spacing: 16) { symptom("\u{819d}\u{76d6}", .knee); symptom("\u{8170}", .lowerBack) }
                    HStack(spacing: 16) { symptom("\u{80a9}\u{8180}", .shoulder); symptom("\u{5934}\u{6655}", .dizziness) }
                    symptom("\u{5176}\u{4ed6}\u{5730}\u{65b9}", .other)
                default:
                    Heading("\u{4eca}\u{5929}\u{505a}\u{4e86}\u{591a}\u{5c11}\u{ff1f}")
                    choice("\u{5168}\u{90e8}\u{505a}\u{5b8c}", completion == .full) { completion = .full }
                    choice("\u{505a}\u{4e86}\u{5927}\u{534a}", completion == .partial) { completion = .partial }
                    choice("\u{505a}\u{4e86}\u{4e00}\u{70b9}", completion == .stopped) { completion = .stopped }
                }
            }
            .padding(.top, 4)
        } footer: {
            if remindToChoose { Text("\u{8bf7}\u{5148}\u{9009}\u{4e00}\u{4e2a}").type(24, .semibold).foregroundStyle(Color.warning) }
            if saveFailed { Text("\u{8fd8}\u{6ca1}\u{8bb0}\u{597d}\u{ff0c}\u{8bf7}\u{518d}\u{70b9}\u{4e00}\u{6b21}").type(24, .semibold).foregroundStyle(Color.warning) }
            Button(saveFailed ? "\u{518d}\u{8bd5}\u{4e00}\u{6b21}" : step == 3 ? "\u{5b8c}\u{6210}" : "\u{4e0b}\u{4e00}\u{6b65}", action: next)
                .buttonStyle(BigButton(kind: answered ? .filled(role?.color ?? .neutral) : .inactive))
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

    /// "\u{6ca1}\u{6709}" and the symptoms exclude each other.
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
        .accessibilityValue(selected ? "\u{5df2}\u{9009}\u{4e2d}" : "")
    }
}

/// Draw once per screen. Changing the credited person only changes the ink.
private struct CompletionMark: View {
    let ink: Color
    let completed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn = false

    var body: some View {
        Circle()
            .fill(ink)
            .overlay {
                Path { pen in
                    pen.move(to: CGPoint(x: 25, y: 49))
                    pen.addQuadCurve(to: CGPoint(x: 41, y: 65), control: CGPoint(x: 34, y: 56))
                    pen.addQuadCurve(to: CGPoint(x: 72, y: 29), control: CGPoint(x: 55, y: 44))
                }
                .trim(from: 0, to: drawn || reduceMotion || !completed ? 1 : 0)
                .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.32).delay(0.1), value: drawn)
            }
            .frame(width: 96, height: 96)
            .accessibilityHidden(true)
            .onAppear { drawn = true }
    }
}

struct CompletionView: View {
    let session: WorkoutSession
    let done: () -> Void
    @Environment(\.modelContext) private var context
    @Query private var sessions: [WorkoutSession]
    @State private var saveFailed = false

    var body: some View {
        let role = session.person.flatMap { Person.Role(rawValue: $0.roleKey) }
        let symptoms = session.checkIn?.discomforts.subtracting([.none, .dizziness]) ?? []
        let count = role.map { TrainingLog(sessions).count($0, in: .month, of: session.startedAt) }
        Page { _ in
            VStack(spacing: 20) {
                CompletionMark(ink: role?.color ?? .neutral, completed: session.endReason == .completed)
                Text(session.endReason == .completed ? "\(session.person?.addressPrefix ?? "")\u{4eca}\u{5929}\u{7ec3}\u{5b8c}\u{4e86}\u{ff01}" : "\(session.person?.addressPrefix ?? "")\u{4eca}\u{5929}\u{8f9b}\u{82e6}\u{4e86}\u{ff01}")
                    .type(34, .bold)
                    .accessibilityAddTraits(.isHeader)
                if let count { Text("\u{8fd9}\u{4e2a}\u{6708}\u{7ec3}\u{4e86} \(count) \u{6b21}").type(28, .semibold) }
                if !symptoms.isEmpty { Note("\u{4e0b}\u{6b21}\u{52a8}\u{4f5c}\u{653e}\u{8f7b}\u{4e00}\u{70b9}\u{3002}\u{8fd8}\u{75bc}\u{5c31}\u{5148}\u{522b}\u{7ec3}\u{ff0c}\u{95ee}\u{95ee}\u{533b}\u{751f}\u{3002}") }
                if saveFailed { Text("\u{8fd8}\u{6ca1}\u{6539}\u{597d}\u{ff0c}\u{8bf7}\u{518d}\u{70b9}\u{4e00}\u{6b21}").type(24, .semibold).foregroundStyle(Color.warning) }
            }
            .multilineTextAlignment(.center)
            .padding(.top, 48)
        } footer: {
            if let role {
                Button("\u{8bb0}\u{9519}\u{4e86}\u{ff0c}\u{662f}\(role.other.title)\u{7ec3}\u{7684}") { reassign(to: role.other) }
                    .buttonStyle(.second(size: 26))
                    .padding(.bottom, 8)
            }
            Button("\u{597d}\u{7684}", action: done).buttonStyle(.main(role?.color ?? .neutral))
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
