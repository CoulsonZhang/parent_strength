struct Exercise: Equatable {
    let name: String
    let target: String
}

struct Interval: Equatable {
    enum Phase: Equatable {
        case preparation, warmup
        case work(round: Int, exercise: Exercise)
        case transition(round: Int)
        case rest, cooldown
    }

    let phase: Phase
    let seconds: Int
}

enum BeginnerV1 {
    static let exercises = [
        Exercise(name: "椅子起立", target: "8–12 次"),
        Exercise(name: "墙面/桌面斜板俯卧撑", target: "8–12 次"),
        Exercise(name: "扶桌单臂哑铃划船", target: "每侧 8–12 次"),
        Exercise(name: "髋铰链/轻哑铃罗马尼亚硬拉", target: "8–12 次"),
        Exercise(name: "扶椅双脚提踵", target: "10–15 次"),
        Exercise(name: "单侧持重站立", target: "每侧 20–30 秒")
    ]

    static let intervals: [Interval] = {
        var plan = [Interval(phase: .preparation, seconds: 60),
                    Interval(phase: .warmup, seconds: 165)]
        for round in 1...2 {
            if round == 2 { plan.append(Interval(phase: .rest, seconds: 45)) }
            for (index, exercise) in exercises.enumerated() {
                if index > 0 {
                    plan.append(Interval(phase: .transition(round: round), seconds: 15))
                }
                plan.append(Interval(phase: .work(round: round, exercise: exercise), seconds: 45))
            }
        }
        plan.append(Interval(phase: .cooldown, seconds: 120))
        return plan
    }()
}
