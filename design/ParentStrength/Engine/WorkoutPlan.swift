import Foundation

struct Interval: Codable, Equatable {
    enum Phase: Codable, Equatable {
        case preparation, warmup
        case work(round: Int, exercise: Exercise)
        case transition(round: Int)
        case rest, cooldown
    }

    let phase: Phase
    let seconds: Int
    var moves: [SmallMove]?
}

enum Pattern: String, Codable, CaseIterable {
    case squat, push, pull, hinge, ankle, carry, balance, core, mobility
}

enum Equipment: String, Codable, CaseIterable { case chair, wall, table, dumbbell }

struct Exercise: Identifiable, Codable, Equatable {
    let id: String
    var version: Int
    let name: String
    var target: String
    let pattern: Pattern
    let equipment: Set<Equipment>
    let contraindications: Set<CheckIn.Discomfort>
    let easier: String
    let harder: String
    var guide: ExerciseGuide
    var dose: Dose?
}

struct Progression: Codable, Equatable {
    enum Load: String, Codable { case bodyweight, light, maintain, reviewIncrease }
    var level = 0
    var easyCount = 0

    func load(for exercise: Exercise) -> Load {
        guard exercise.equipment.contains(.dumbbell) else { return .bodyweight }
        return level == 0 ? .light : level == 1 ? .maintain : .reviewIncrease
    }

    mutating func update(from session: WorkoutSession, exercise: Exercise) {
        let previous = easyCount
        easyCount = 0
        guard let check = session.checkIn else {
            if session.endReason == .discomfort { level = 0 }
            return
        }
        if !exercise.contraindications.isDisjoint(with: check.discomforts)
            || !check.discomforts.isDisjoint(with: CheckIn.Discomfort.redFlags) || check.discomforts.contains(.other)
            || session.endReason == .discomfort {
            level = 0
        } else if check.difficulty == .tooHard {
            level = max(0, level - 1)
        } else if session.endReason == .completed, check.completion == .full,
                  check.difficulty == .easy, check.discomforts == [.none],
                  !session.skippedExercises.contains(where: { skip in
                      skip.exerciseID.map { $0 == exercise.id } ?? (skip.name == exercise.name)
                  }),
                  level < 2 {
            easyCount = previous + 1
            if easyCount >= 2 { level += 1; easyCount = 0 }
        }
    }
}

struct WorkoutPlan: Codable, Equatable {
    struct Slot: Codable, Equatable {
        let pattern: Pattern
        let candidates: [String]
        init(_ pattern: Pattern, _ candidates: String...) {
            self.pattern = pattern
            self.candidates = candidates
        }
    }
    let id: String
    let version: Int
    let slots: [Slot]

    static let a = practice(.introduction, alternate: false)
    static let b = practice(.introduction, alternate: true)

    static func practice(_ stage: PracticeStage, alternate: Bool, version: Int = 5) -> WorkoutPlan {
        let row = Slot(.pull, "row"), hinge = Slot(.hinge, stage.hinge)
        return WorkoutPlan(id: alternate ? "B" : "A", version: version, slots: [
            Slot(.balance, "tandem"),
            Slot(.squat, "chairStand"), Slot(.push, "wallPush"),
            alternate ? hinge : row, alternate ? row : hinge,
            Slot(.ankle, "heelRaise")
        ])
    }

    // Proposed B revision. Deliberately unavailable with the current library.
    static let pendingB = WorkoutPlan(id: "B", version: 2, slots: [
        Slot(.squat, "supportedSquat"), Slot(.hinge, "kickback"), Slot(.balance, "tandem"),
        Slot(.pull, "seatedRow"), Slot(.push, "seatedPress"), Slot(.core, "seatedMarch")
    ])

    enum Failure: Error { case invalidLibrary, reviewRequired, unavailable(Pattern) }

    func compose(stage: PracticeStage = .introduction, library supplied: [Exercise]? = nil,
                 equipment: Set<Equipment> = Set(Equipment.allCases),
                 pain: Set<CheckIn.Discomfort> = [],
                 states: [String: Progression] = [:]) throws -> SessionProgram {
        let modern = version == 5
        var library = supplied ?? ExerciseLibrary.practice(stage)
        if modern {
            for i in library.indices {
                guard let dose = library[i].dose else { continue }
                guard dose == Dose(dose.movement,stage:stage) || dose == Dose(dose.movement,stage:stage,modern:true) else { throw Failure.invalidLibrary }
                let updated = Dose(dose.movement, stage: stage, modern: true)
                library[i].dose = updated
                library[i].target = updated.target
                library[i].guide.amount = updated.target
                if dose.movement == .tandem && stage == .introduction {
                    library[i].guide.spokenAmount = "每边最多十五秒。"
                }
            }
        }
        let legacy = version == 1 && id == "A" && library == ExerciseLibrary.original
        guard slots.count == 6, Set(library.map(\.id)).count == library.count,
              library.allSatisfy({ !$0.id.isEmpty && $0.version > 0 }) else { throw Failure.invalidLibrary }
        guard pain.isDisjoint(with: CheckIn.Discomfort.redFlags.union([.other])) else { throw Failure.reviewRequired }
        var selected = [Exercise]()
        var loads = [String: Progression.Load]()
        var starting = [String: Progression]()
        for slot in slots {
            let options = slot.candidates.compactMap { id in library.first { $0.id == id } }
            guard let exercise = options.first(where: {
                ExerciseLibrary.allowed($0.id, planVersion: version) && $0.pattern == slot.pattern && $0.equipment.isSubset(of: equipment)
                    && $0.contraindications.isDisjoint(with: pain) && loads[$0.id] == nil
            }) else { throw Failure.unavailable(slot.pattern) }
            if !legacy {
                guard let dose = exercise.dose, dose == Dose(dose.movement, stage: stage, modern: modern),
                      exercise.guide.bothSides == (dose.switchSeconds > 0),
                      slot.pattern != .hinge || exercise.id == stage.hinge else { throw Failure.invalidLibrary }
            }
            selected.append(exercise)
            let state = states[exercise.id] ?? Progression()
            starting[exercise.id] = state
            loads[exercise.id] = state.load(for: exercise)
        }
        let revised = version >= 4
        var intervals = [
            Interval(phase: .preparation, seconds: modern ? 20 : 60),
            Interval(phase: .warmup, seconds: modern ? 150 : 165, moves: revised ? SmallMove.warmupV3 : nil)
        ]
        for round in 1...2 {
            if round == 2 { intervals.append(Interval(phase: .rest, seconds: modern && stage == .introduction ? 35 : 45)) }
            for (index, exercise) in selected.enumerated() {
                if modern {
                    let buffer = (stage == .introduction ? 20 : 22) + (exercise.id == "row" ? 10 : 0)
                    intervals.append(Interval(phase: .transition(round: round), seconds: buffer))
                } else if index > 0 { intervals.append(Interval(phase: .transition(round: round), seconds: stage.transition)) }
                intervals.append(Interval(phase: .work(round: round, exercise: exercise), seconds: exercise.dose?.seconds ?? 45))
            }
        }
        if modern { intervals.append(Interval(phase: .transition(round: 2), seconds: 15)) }
        let cooldown = revised ? SmallMove.cooldownV3(alternate: id == "B") : nil
        intervals.append(Interval(phase: .cooldown, seconds: 120, moves: cooldown))
        guard intervals.reduce(0, { $0 + $1.seconds }) == stage.minutes * 60 else { throw Failure.invalidLibrary }
        return SessionProgram(format: legacy ? 1 : 2, plan: self, intervals: intervals, states: starting, loads: loads)
    }
}

struct SessionProgram: Codable, Equatable {
    let format: Int
    let plan: WorkoutPlan
    let intervals: [Interval]
    let states: [String: Progression]
    let loads: [String: Progression.Load]

    var exercises: [Exercise] {
        intervals.compactMap {
            if case let .work(1, exercise) = $0.phase { return exercise }
            return nil
        }
    }
}

enum BeginnerV1 {
    static let program = try! WorkoutPlan(id: "A", version: 1, slots: [
        .init(.squat, "chairStand"), .init(.push, "wallPush"), .init(.pull, "row"),
        .init(.hinge, "hinge"), .init(.ankle, "heelRaise"), .init(.carry, "suitcase")
    ]).compose(library: ExerciseLibrary.original)
    static let exercises = program.exercises
    static let intervals = program.intervals
}

extension Person {
    // Two weekly visits. A missed week or duplicate visit on one day cannot
    // substitute for practice. Only completed v2 training days qualify.
    func practiceStage(now: Date = .now, calendar: Calendar = .current) -> PracticeStage {
        let today = calendar.startOfDay(for: now)
        let days = Set((sessions ?? []).compactMap { session -> Date? in
            guard session.startedAt < today, session.endedAt != nil, session.endReason == .completed,
                  !session.restedEarly, session.skippedExercises.isEmpty, session.checkIn?.completion == .full,
                  session.checkIn?.discomforts == [CheckIn.Discomfort.none],
                  session.checkIn?.difficulty != .tooHard, session.program?.format == 2 else { return nil }
            return calendar.startOfDay(for: session.startedAt)
        })
        guard let first = days.min(), let elapsed = calendar.dateComponents([.day], from: first, to: today).day,
              elapsed >= 14, days.count >= 4 else { return .introduction }
        return elapsed >= 21 && days.count >= 6 ? .ongoing : .weekThree
    }

    enum LastTime: Equatable { case fine, sore(String), review, previousStop }

    /// What the last workout means for this one. Asked before anyone moves a chair.
    var lastTime: LastTime {
        let latest = (sessions ?? []).filter { $0.endedAt != nil }.max { $0.startedAt < $1.startedAt }
        if let stop = stoppedBeforeTrainingAt, stop > (latest?.startedAt ?? .distantPast) { return .previousStop }
        guard let latest else { return .fine }
        let symptoms = (latest.checkIn?.discomforts ?? []).subtracting([.none])
        if !symptoms.isDisjoint(with: CheckIn.Discomfort.redFlags) { return .review }
        if symptoms.isEmpty { return latest.endReason == .discomfort ? .previousStop : .fine }
        let order: [CheckIn.Discomfort] = [.knee, .lowerBack, .shoulder]
        let names = order.filter(symptoms.contains).map(\.name)
        return .sore(names.isEmpty ? CheckIn.Discomfort.other.name : names.joined(separator: "、"))
    }

    func nextProgram(symptomsResolved: Bool = false, now: Date = .now) throws -> SessionProgram {
        let history = (sessions ?? []).filter { $0.endedAt != nil }.sorted { $0.startedAt > $1.startedAt }
        let latest = history.first
        if !symptomsResolved && lastTime != .fine { throw WorkoutPlan.Failure.reviewRequired }
        let symptoms = symptomsResolved ? [] : latest?.checkIn?.discomforts ?? []
        let stage = practiceStage(now: now)
        let last = history.first { $0.endReason == .completed && $0.program?.format == 2 }
        let alternate = stage != .introduction && last?.program?.plan.id == "A"
        // Guided counts do not measure actual repetitions or establish load readiness.
        return try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage, pain: symptoms)
    }
}

extension SessionProgram {
    /// Without the names and hints this app version writes itself. Rewording a warm-up move must not
    /// make a workout that was interrupted before the update impossible to continue.
    private var wordless: Self {
        let plain = intervals.map { interval -> Interval in
            var copy = interval
            copy.moves = interval.moves?.map { SmallMove(name: "", hint: "", motion: $0.motion) }
            if case let .work(round, exercise) = interval.phase, let move = SupportedMove(rawValue: exercise.id) {
                var same = exercise
                same.guide = move.exercise.guide
                copy = Interval(phase: .work(round: round, exercise: same), seconds: interval.seconds)
            }
            return copy
        }
        return Self(format: format, plan: plan, intervals: plain, states: states, loads: loads)
    }

    var isPlayable: Bool {
        guard (1...5).contains(plan.version), intervals.count == (plan.version == 5 ? 29 : 26), intervals.allSatisfy({ (1...3600).contains($0.seconds) }),
              exercises.count == 6 else { return false }
        guard !intervals.contains(where: {
            if case let .work(_,e) = $0.phase { return e.id == "seatedTurn" || (format == 1 && SupportedMove(rawValue:e.id) != nil) }
            return $0.moves?.contains { $0.motion?.hasPrefix("seatedTurn") == true } == true
        }) else { return false }
        if format == 1 {
            return intervals.allSatisfy { interval in
                guard case let .work(_, exercise) = interval.phase else { return true }
                return exercise.dose == nil && exercise.id != "suitcaseWalk"
            }
        }
        guard format == 2 else { return false }
        // Validate against the stored first round, preserving its guide and load choices.
        let stage: PracticeStage
        if exercises.compactMap({ $0.dose?.reps }).first == 5 { stage = .introduction }
        else { stage = exercises.contains { $0.id == "wallHinge" } ? .weekThree : .ongoing }
        if plan.version >= 4 {
            guard plan == WorkoutPlan.practice(stage, alternate: plan.id == "B", version: plan.version),
                  exercises.first?.dose?.movement == .tandem else { return false }
        }
        guard let expected = try? plan.compose(stage: stage, library: exercises, states: states) else { return false }
        return expected.replacingBalance(supported).wordless == wordless
    }
}
