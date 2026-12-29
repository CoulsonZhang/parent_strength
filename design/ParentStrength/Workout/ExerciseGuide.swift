/// Plain-language wording and artwork for each engine exercise (UX-DESIGN 5.3, 6.2).
struct ExerciseGuide: Codable, Equatable {
    let name: String
    var amount: String
    let hint: String
    let setup: String
    var spokenAmount: String
    let spokenHint: String
    var spokenSetup: String
    let image: String?
    var bothSides = false
    var mirrorOnSwitch = true

    static func of(_ exercise: Exercise) -> ExerciseGuide {
        var guide = exercise.guide
        if exercise.id == "row", exercise.dose == nil {
            guide.amount = "每边慢慢练，不赶次数"
            guide.spokenAmount = "慢慢练，不赶次数。"
        }
        return guide
    }

}

/// Small moves inside the engine's single warmup and cooldown intervals.
struct SmallMove: Equatable {
    let name: String
    let hint: String

    static let seconds = 30
    static let warmup = [
        SmallMove(name: "\u{539f}\u{5730}\u{8e0f}\u{6b65}", hint: "\u{6162}\u{6162}\u{6765}"),
        SmallMove(name: "\u{8f6c}\u{8f6c}\u{80a9}\u{8180}", hint: "\u{80a9}\u{8180}\u{653e}\u{677e}\u{ff0c}\u{6162}\u{6162}\u{8f6c}"),
        SmallMove(name: "\u{6276}\u{684c}\u{62ac}\u{817f}", hint: "\u{6276}\u{7a33}\u{684c}\u{5b50}\u{ff0c}\u{5de6}\u{53f3}\u{8f6e}\u{6d41}"),
        SmallMove(name: "\u{6276}\u{684c}\u{5f2f}\u{9acb}", hint: "\u{6276}\u{7a33}\u{684c}\u{5b50}\u{ff0c}\u{80cc}\u{633a}\u{76f4}"),
        SmallMove(name: "\u{6162}\u{6162}\u{5750}\u{7ad9}", hint: "\u{811a}\u{8e29}\u{7a33}\u{ff0c}\u{6162}\u{6162}\u{5750}\u{4e0b}")
    ]
    static let cooldown = [
        SmallMove(name: "\u{6162}\u{6162}\u{8d70}\u{52a8}", hint: "\u{6162}\u{6162}\u{8d70}\u{4e00}\u{8d70}"),
        SmallMove(name: "\u{6276}\u{5899}\u{62c9}\u{5c0f}\u{817f}", hint: "\u{6276}\u{7a33}\u{5899}\u{ff0c}\u{5de6}\u{53f3}\u{8f6e}\u{6d41}"),
        SmallMove(name: "\u{6253}\u{5f00}\u{80f8}\u{53e3}", hint: "\u{80a9}\u{8180}\u{653e}\u{677e}\u{ff0c}\u{81ea}\u{7136}\u{547c}\u{5438}"),
        SmallMove(name: "\u{5750}\u{4e0b}\u{6162}\u{547c}\u{5438}", hint: "\u{6162}\u{6162}\u{5438}\u{6c14}\u{ff0c}\u{6162}\u{6162}\u{547c}\u{6c14}")
    ]

    static func moves(in phase: Interval.Phase) -> [SmallMove]? {
        switch phase {
        case .warmup: warmup
        case .cooldown: cooldown
        default: nil
        }
    }
}

extension WorkoutTimer {
    /// Whole seconds since the current interval began.
    var elapsed: Int { (current?.seconds ?? 0) - countdown }

    var previousWasWeighted: Bool {
        guard index > 0, case let .work(_, exercise) = intervals[index - 1].phase else { return false }
        return exercise.equipment.contains(.dumbbell)
    }

    /// The next exercise in the plan, looking past transitions and rest.
    var upcoming: Exercise? {
        guard index + 1 < intervals.count else { return nil }
        for interval in intervals[(index + 1)...] {
            if case let .work(_, exercise) = interval.phase { return exercise }
        }
        return nil
    }

    /// Entering round one is what makes a workout count.
    var hasReachedRoundOne: Bool {
        intervals.prefix(index + 1).contains { if case .work = $0.phase { true } else { false } }
    }

    var smallMoveIndex: Int? {
        guard let current, let moves = SmallMove.moves(in: current.phase) else { return nil }
        let step = elapsed / SmallMove.seconds
        return step < moves.count ? step : nil
    }

    var canSkip: Bool {
        if case .work = current?.phase { return true }
        return smallMoveIndex != nil
    }

    /// Name shown on the pause and continue screens.
    var placeName: String {
        guard let current else { return "" }
        if let step = smallMoveIndex, let moves = SmallMove.moves(in: current.phase) { return moves[step].name }
        switch current.phase {
        case .preparation: return "\u{51c6}\u{5907}"
        case let .work(_, exercise): return ExerciseGuide.of(exercise).name
        case .rest where elapsed < 30: return "\u{6b47}\u{4e00}\u{6b47}"
        default: return upcoming.map { "\u{51c6}\u{5907}\u{505a}" + ExerciseGuide.of($0).name } ?? "\u{653e}\u{677e}"
        }
    }

    /// Seconds left in what the user sees as one step.
    var visibleCountdown: Int {
        if let pace { return pace.remaining }
        guard let current, let step = smallMoveIndex else { return countdown }
        return countdown - (current.seconds - (step + 1) * SmallMove.seconds)
    }
}
