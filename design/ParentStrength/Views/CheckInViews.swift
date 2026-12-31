import SwiftData
import SwiftUI

/// Three questions about a workout that is already saved.
struct CheckInView: View {
    let session: WorkoutSession
    let done: () -> Void
    /// The final height of the red mountain. Nil draws it as designed.
    let mountain: Double?
    var returnHome: () -> Void = {}
    let say: (CoachScript.Line) -> Void
    let hush: () -> Void
    @Environment(\.modelContext) private var context
    @State private var step = 1
    @State private var difficulty: CheckIn.Difficulty?
    @State private var discomforts: Set<CheckIn.Discomfort> = []
    @State private var completion: CheckIn.Completion?
    @State private var showDizzyAdvice = false
    @State private var showEmergency = false
    @State private var saveFailed = false

    init(session: WorkoutSession, mountain: Double? = nil, returnHome: @escaping () -> Void = {},
         say: @escaping (CoachScript.Line) -> Void = { _ in }, hush: @escaping () -> Void = {}, done: @escaping () -> Void) {
        self.mountain = mountain
        self.say = say
        self.hush = hush
        self.returnHome = returnHome
        self.session = session
        self.done = done
        #if DEBUG
        if Demo.name == "symptoms" || Demo.name == "where" {
            _step = State(initialValue:2)
            _locations = State(initialValue:Demo.name == "where")
            _difficulty = State(initialValue:.moderate)
        }
        if Demo.reference {
            if Demo.name == "checkin" { _difficulty = State(initialValue:.moderate) }
            if Demo.name == "where" { _discomforts = State(initialValue:[.knee]) }
            if Demo.name == "amount" { _completion = State(initialValue:.full) }
        }
        if Demo.name == "amount" {
            _step = State(initialValue: 3)
            _difficulty = State(initialValue: .moderate)
            _discomforts = State(initialValue: [.none])
        }
        #endif
    }

    var body: some View {
        Group {
            if showEmergency {
                // 点错了 goes back to where they came from: question 2 with its answers, or the dizziness page.
                UnwellCheckView(who: who, afterWorkout: true, hush: hush, confirm: { showEmergency = false; showDizzyAdvice = false; step = 3 },
                                back: { showEmergency = false })
            } else if showDizzyAdvice {
                WindowPage(id:86,who:who) { key in
                    if key == "还是不舒服" { openEmergency() } else { showDizzyAdvice = false; step = 3 }
                }.modifier(TapGuard(seconds: TapGuard.careful))
            } else {
                question
            }
        }
        .modifier(TapGuard())
        .id(showEmergency ? -1 : showDizzyAdvice ? 0 : step)
    }

    private var who: String { session.person?.companion.rawValue ?? "min" }

    private func openEmergency() {
        showEmergency = true
        say(CoachScript.discomfort)
    }

    @State private var locations = false
    private var question: some View {
        let effort: [String:CheckIn.Difficulty] = ["轻松":.easy,"正好":.moderate,"有点难":.challenging,"太难了":.tooHard]
        let whereMap: [String:CheckIn.Discomfort] = ["膝盖":.knee,"腰":.lowerBack,"肩膀":.shoulder,"头晕":.dizziness,"胸口痛\n喘不上气":.chest,"其他地方":.other]
        let amount: [String:CheckIn.Completion] = ["全都做了":.full,"做了大半":.partial,"做了一点":.stopped]
        let id = step == 1 ? 40 : step == 3 ? 43 : locations ? 42 : 41
        let chosen = Set(effort.filter { $0.value == difficulty }.keys)
            .union(whereMap.filter { discomforts.contains($0.value) }.keys)
            .union(amount.filter { $0.value == completion }.keys)
        return WindowPage(id:id,selected:chosen,growth:mountain.map { CGFloat($0) },disabled:answered ? [] : ["下一步","好了"]) { key in
            if let answer = effort[key] { difficulty = answer }
            else if let answer = amount[key] { completion = answer }
            else if let answer = whereMap[key] { discomforts = Self.toggled(answer,in:discomforts) }
            else if key == "有" { discomforts.remove(.none); locations = true }
            else if key == "没有" { locations = false; discomforts = [.none]; next() }
            else if key == "返回" {
                if step == 2 && locations { locations = false } else { step -= 1 }
            } else { next() }
        }.modifier(TapGuard(seconds: id == 41 ? TapGuard.careful : 0.5)).id(id)
        .saveRecovery($saveFailed, retry: next, home: { context.rollback(); returnHome() })
    }

    private var answered: Bool {
        switch step {
        case 1: difficulty != nil
        case 2: !discomforts.isEmpty
        default: completion != nil
        }
    }

    private func next() {
        guard answered else { return }
        switch step {
        case 1: step = 2
        case 2:
            // Saved here too, so walking away before question 3 keeps the symptoms.
            guard save() else { return }
            if discomforts.contains(.chest) { openEmergency() }
            else if discomforts.contains(.dizziness) { showDizzyAdvice = true } else { step = 3 }
        default: if save() { done() }
        }
    }

    private func save() -> Bool {
        guard let difficulty else { return false }
        session.recordFeedback(difficulty, discomforts, completion: step == 3 ? completion : nil)
        do { try context.save(); saveFailed = false } catch { saveFailed = true }
        return !saveFailed
    }

    /// "没有" and the symptoms exclude each other.
    static func toggled(_ value: CheckIn.Discomfort, in chosen: Set<CheckIn.Discomfort>) -> Set<CheckIn.Discomfort> {
        if value == .none { return chosen == [.none] ? [] : [.none] }
        return chosen.subtracting([.none]).symmetricDifference([value])
    }

}

struct CompletionView: View {
    @State private var feedback = false
    let session: WorkoutSession
    let done: () -> Void

    var body: some View {
        let date = session.endedAt ?? session.startedAt
        let n = max(1,session.person.map { TrainingLog($0).count(in:.month,of:date) } ?? 1)
        let month = Calendar.current.component(.month,from:date)
        let name = ["一","二","三","四","五","六","七","八","九","十","十一","十二"][month-1]
        let symptoms = session.checkIn?.discomforts.subtracting([.none,.chest,.dizziness]) ?? []
        WindowPage(id:Self.earnedSeal(session) ? 44 : 45,date:date,
                   words:[1:symptoms.isEmpty ? "\(name)月，第 \(n) 座山" : "这两天放轻一点，还疼就多歇一天。"]) { _ in done() }
        .overlay(alignment: .topTrailing) {
            if session.person?.profileID != nil && session.sessionID != nil {
                Button { feedback = true } label: {
                    Text("说说感受").font(.title3.bold()).padding(.horizontal, 16)
                        .frame(minHeight: 56).background(.regularMaterial, in: Capsule())
                        .contentShape(Capsule())
                }.padding()
            }
        }
        // Under the sheet this page must not be read or pressed, whoever holds the phone.
        .accessibilityHidden(feedback).allowsHitTesting(!feedback)
        .sheet(isPresented: $feedback) { FeedbackSheet(session: session) }
    }

    static func earnedSeal(_ session: WorkoutSession) -> Bool {
        session.endReason == .completed && !session.mostlySkipped && session.checkIn?.completion == .full &&
            session.checkIn?.discomforts.subtracting([.none]).isEmpty == true
    }

    /// "练完了" only when most of it was really done, by the record and by their own answer.
    static func title(_ session: WorkoutSession) -> String {
        let finished = session.endReason == .completed && !session.mostlySkipped && session.checkIn?.completion == .full
        return (session.person?.addressPrefix ?? "") + (finished ? "今天练完了！" : "今天辛苦了！")
    }
}
