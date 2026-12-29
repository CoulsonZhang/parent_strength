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
            || check.discomforts.contains(.dizziness) || check.discomforts.contains(.other)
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

    static func practice(_ stage: PracticeStage, alternate: Bool) -> WorkoutPlan {
        let row = Slot(.pull, "row"), hinge = Slot(.hinge, stage.hinge)
        return WorkoutPlan(id: alternate ? "B" : "A", version: 3, slots: [
            Slot(.squat, "chairStand"), Slot(.push, "wallPush"),
            alternate ? hinge : row, alternate ? row : hinge,
            Slot(.ankle, "heelRaise"), Slot(.carry, "suitcase")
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
        let library = supplied ?? ExerciseLibrary.practice(stage)
        let legacy = version == 1 && id == "A" && library == ExerciseLibrary.original
        guard slots.count == 6, Set(library.map(\.id)).count == library.count,
              library.allSatisfy({ !$0.id.isEmpty && $0.version > 0 }) else { throw Failure.invalidLibrary }
        guard pain.isDisjoint(with: [.dizziness, .other]) else { throw Failure.reviewRequired }
        var selected = [Exercise]()
        var loads = [String: Progression.Load]()
        var starting = [String: Progression]()
        for slot in slots {
            let options = slot.candidates.compactMap { id in library.first { $0.id == id } }
            guard let exercise = options.first(where: {
                $0.id != "suitcaseWalk" && $0.pattern == slot.pattern && $0.equipment.isSubset(of: equipment)
                    && $0.contraindications.isDisjoint(with: pain) && loads[$0.id] == nil
            }) else { throw Failure.unavailable(slot.pattern) }
            if !legacy {
                guard let dose = exercise.dose, dose == Dose(dose.movement, stage: stage),
                      exercise.guide.bothSides == (dose.switchSeconds > 0),
                      slot.pattern != .hinge || exercise.id == stage.hinge else { throw Failure.invalidLibrary }
            }
            selected.append(exercise)
            let state = states[exercise.id] ?? Progression()
            starting[exercise.id] = state
            loads[exercise.id] = state.load(for: exercise)
        }
        var intervals = [Interval(phase: .preparation, seconds: 60), Interval(phase: .warmup, seconds: 165)]
        for round in 1...2 {
            if round == 2 { intervals.append(Interval(phase: .rest, seconds: 45)) }
            for (index, exercise) in selected.enumerated() {
                if index > 0 { intervals.append(Interval(phase: .transition(round: round), seconds: stage.transition)) }
                intervals.append(Interval(phase: .work(round: round, exercise: exercise), seconds: exercise.dose?.seconds ?? 45))
            }
        }
        intervals.append(Interval(phase: .cooldown, seconds: 120))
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

    func nextProgram(symptomsResolved: Bool = false, now: Date = .now) throws -> SessionProgram {
        let history = (sessions ?? []).filter { $0.endedAt != nil }.sorted { $0.startedAt > $1.startedAt }
        let latest = history.first
        if !symptomsResolved && latest?.endReason == .discomfort { throw WorkoutPlan.Failure.reviewRequired }
        let symptoms = symptomsResolved ? [] : latest?.checkIn?.discomforts ?? []
        let stage = practiceStage(now: now)
        let last = history.first { $0.endReason == .completed && $0.program?.format == 2 }
        let alternate = stage != .introduction && last?.program?.plan.id == "A"
        // Guided counts do not measure actual repetitions or establish load readiness.
        return try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage, pain: symptoms)
    }
}

extension SessionProgram {
    var isPlayable: Bool {
        guard intervals.count == 26, intervals.allSatisfy({ (1...3600).contains($0.seconds) }),
              exercises.count == 6 else { return false }
        if format == 1 {
            return intervals.allSatisfy { interval in
                guard case let .work(_, exercise) = interval.phase else { return true }
                return exercise.dose == nil && exercise.id != "suitcaseWalk"
            }
        }
        guard format == 2 else { return false }
        // Validate against the stored first round, preserving its guide and load choices.
        let stage: PracticeStage
        if exercises.first?.dose?.reps == 5 { stage = .introduction }
        else { stage = exercises.contains { $0.id == "wallHinge" } ? .weekThree : .ongoing }
        guard let expected = try? plan.compose(stage: stage, library: exercises, states: states) else { return false }
        return expected == self
    }
}
