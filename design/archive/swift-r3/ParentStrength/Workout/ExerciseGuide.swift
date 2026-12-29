/// Plain-language wording and artwork for each engine exercise (UX-DESIGN 5.3, 6.2).
struct ExerciseGuide: Equatable {
    let name: String
    let amount: String
    let hint: String
    let setup: String
    let spokenAmount: String
    let spokenHint: String
    let spokenSetup: String
    let image: String?
    var bothSides = false

    static func of(_ exercise: Exercise) -> ExerciseGuide {
        guard let index = BeginnerV1.exercises.firstIndex(of: exercise), index < all.count else {
            return ExerciseGuide(name: exercise.name, amount: exercise.target, hint: "慢慢来", setup: "先站稳",
                                 spokenAmount: "慢慢来。", spokenHint: "慢慢来。", spokenSetup: "先站稳。", image: nil)
        }
        return all[index]
    }

    /// Same order as BeginnerV1.exercises.
    static let all = [
        ExerciseGuide(name: "椅子起立", amount: "8-12 次", hint: "脚踩稳，慢慢坐下",
                      setup: "坐到椅子前半边，脚踩稳",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "站起来呼气，慢慢坐下。",
                      spokenSetup: "坐到椅子前半边，脚踩稳。", image: "01_chair_stand"),
        ExerciseGuide(name: "推墙俯卧撑", amount: "8-12 次", hint: "身体挺直，慢慢推",
                      setup: "面对墙，双手扶墙",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "身体挺直，慢慢靠近，再推开。",
                      spokenSetup: "面对墙，双手扶墙。", image: "02_wall_pushup"),
        ExerciseGuide(name: "单手划船", amount: "每边约 8 次", hint: "扶稳桌子，手肘往后拉",
                      setup: "拿一只哑铃，站到桌边",
                      spokenAmount: "每边约八次，慢慢来。", spokenHint: "手肘往后拉，别耸肩。",
                      spokenSetup: "左手扶桌，右手拿哑铃。", image: "03_dumbbell_row", bothSides: true),
        ExerciseGuide(name: "屁股向后推", amount: "8-12 次", hint: "背挺直，膝盖微弯",
                      setup: "双手拿哑铃，两脚分开",
                      spokenAmount: "做八到十二次，慢慢来。", spokenHint: "背挺直，膝盖微微弯。",
                      spokenSetup: "双手拿哑铃，两脚分开。", image: "04_hip_hinge"),
        ExerciseGuide(name: "扶稳踮脚", amount: "10-15 次", hint: "扶住桌边，慢起慢落",
                      setup: "放下哑铃，扶住桌边",
                      spokenAmount: "做十到十五次，慢慢来。", spokenHint: "慢慢踮起来，慢慢落下。",
                      spokenSetup: "放下哑铃，扶住桌边。", image: "05_heel_raise"),
        ExerciseGuide(name: "提重站立", amount: "每边 20 秒", hint: "站直，别往一边歪",
                      setup: "靠近桌子，右手提哑铃",
                      spokenAmount: "每边二十秒。", spokenHint: "站直，别往一边歪。",
                      spokenSetup: "靠近桌子，右手提哑铃。", image: "06_weighted_stand", bothSides: true)
    ]
}

/// Small moves inside the engine's single warmup and cooldown intervals.
struct SmallMove: Equatable {
    let name: String
    let hint: String

    static let seconds = 30
    static let warmup = [
        SmallMove(name: "原地踏步", hint: "慢慢来"),
        SmallMove(name: "转转肩膀", hint: "肩膀放松，慢慢转"),
        SmallMove(name: "扶桌抬腿", hint: "扶稳桌子，左右轮流"),
        SmallMove(name: "扶桌弯髋", hint: "扶稳桌子，背挺直"),
        SmallMove(name: "慢慢坐站", hint: "脚踩稳，慢慢坐下")
    ]
    static let cooldown = [
        SmallMove(name: "慢慢走动", hint: "慢慢走一走"),
        SmallMove(name: "扶墙拉小腿", hint: "扶稳墙，左右轮流"),
        SmallMove(name: "打开胸口", hint: "肩膀放松，自然呼吸"),
        SmallMove(name: "坐下慢呼吸", hint: "慢慢吸气，慢慢呼气")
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
        case .preparation: return "准备"
        case let .work(_, exercise): return ExerciseGuide.of(exercise).name
        case .rest where elapsed < 30: return "歇一歇"
        default: return upcoming.map { "准备做" + ExerciseGuide.of($0).name } ?? "放松"
        }
    }

    /// Seconds left in what the user sees as one step.
    var visibleCountdown: Int {
        guard let current, let step = smallMoveIndex else { return countdown }
        return countdown - (current.seconds - (step + 1) * SmallMove.seconds)
    }
}
