/// Plain-language wording and artwork for each engine exercise (UX-DESIGN 5.3, 6.2).
struct ExerciseGuide: Codable, Equatable {
    let name: String
    var amount: String
    let hint: String
    var setup: String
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
struct SmallMove: Codable, Equatable {
    let name: String
    let hint: String

    var motion: String?

    static let warmupV3 = [
        warmup[0],
        SmallMove(name: "手指上移", hint: "面对墙站好", motion: "fingerMarch"),
        SmallMove(name: "左右重心转移", hint: "双手扶固定台面，两脚不离地", motion: "weightShift"),
        warmup[3], warmup[4]
    ]

    static func cooldownV3(alternate: Bool) -> [SmallMove] {
        let start = alternate ? [
            SmallMove(name: "坐姿伸上背", hint: "坐稳，双手往前推", motion: "neckBackStretch"),
            SmallMove(name: "坐姿开胸", hint: "坐稳扶椅背，轻轻开胸", motion: "chestOpen")
        ] : [
            SmallMove(name: "小腿拉伸", hint: "扶稳，右脚往后", motion: "calfStretch.right"),
            SmallMove(name: "小腿拉伸", hint: "扶稳，左脚往后", motion: "calfStretch.left")
        ]
        return start + [
            SmallMove(name: "坐姿伸腿后侧", hint: "坐稳，右腿伸直", motion: "seatedHamstring.right"),
            SmallMove(name: "坐姿伸腿后侧", hint: "坐稳，左腿伸直", motion: "seatedHamstring.left")
        ]
    }

    func instruction(_ second: Int) -> String {
        switch motion {
        case "fingerMarch":
            return second < 4 ? hint : second < 12 ? "手指往上爬" : second < 22 ? "动动手指" : "慢慢爬下来"
        case "weightShift":
            guard (3..<27).contains(second) else { return second < 3 ? "双手扶稳台面" : "回中间站稳" }
            let offset = (second - 3) % 12
            if offset % 6 >= 4 { return "回到中间" }
            if offset % 6 >= 2 { return "停住" }
            return offset < 6 ? "重心移到右脚" : "重心移到左脚"
        case nil: return name
        default:
            if second < 5 { return hint }
            if second >= 25 { return "慢慢放松" }
            if motion?.hasPrefix("calfStretch") == true { return motion == "calfStretch.right" ? "右脚跟踩实" : "左脚跟踩实" }
            return motion?.hasPrefix("seatedHamstring") == true ? "背伸长，轻折髋" : "保持，自然呼吸"
        }
    }

    func spoken(_ second: Int) -> String? {
        switch motion {
        case "weightShift":
            return [0: "双手扶稳台面。", 3: "脚不离地，慢慢向右。", 7: "回中间。", 9: "慢慢向左。",
                    13: "回中间。", 15: "慢慢向右。", 19: "回中间。", 21: "慢慢向左。", 25: "回中间，站稳。"][second]
        case "fingerMarch":
            return [0: hint, 4: instruction(4), 12: instruction(12), 22: instruction(22)][second]
        case nil: return second == 0 ? name + "，" + hint : nil
        default:
            let hold = motion?.hasPrefix("calfStretch") == true ? instruction(5) + "，前膝微弯。" : instruction(5)
            return [0: hint, 5: hold, 15: "慢慢呼吸。", 25: instruction(25)][second]
        }
    }

    static let seconds = 30
    static let warmup = [
        SmallMove(name: "原地踏步", hint: "慢慢来"),
        SmallMove(name: "转转肩膀", hint: "肩膀放松，慢慢转"),
        SmallMove(name: "扶桌抬腿", hint: "扶稳桌子，左右轮流"),
        SmallMove(name: "屁股向后推", hint: "扶稳桌子，背挺直"),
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
        guard let current, let moves = current.moves ?? SmallMove.moves(in: current.phase) else { return nil }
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
        if let step = smallMoveIndex, let moves = current.moves ?? SmallMove.moves(in: current.phase) { return moves[step].name }
        switch current.phase {
        case .preparation: return "准备"
        case let .work(_, exercise): return ExerciseGuide.of(exercise).name
        case .rest where elapsed < 30: return "歇一歇"
        default: return upcoming.map { "准备做" + ExerciseGuide.of($0).name } ?? "放松"
        }
    }

    /// Seconds left in what the user sees as one step.
    var visibleCountdown: Int {
        if let pace { return pace.remaining }
        guard let current, let step = smallMoveIndex else { return countdown }
        return countdown - (current.seconds - (step + 1) * SmallMove.seconds)
    }
}
