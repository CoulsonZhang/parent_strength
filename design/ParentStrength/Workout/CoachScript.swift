/// The voice script in UX-DESIGN 6.2. Pure text and timing, delivered through CuePlanner.Event.line.
enum CoachScript {
    struct Line: Equatable {
        let text: String
        var priority = CuePlanner.Priority.normal
        var id: String?
    }

    static let pause = Line(text: "停下了，歇一会儿。")
    static let backFromUnwell = Line(text: "好，先歇着，不着急。")
    static let undone = Line(text: VoiceScript.lines["pause.undo"]!)
    static let audioLost = Line(text: VoiceScript.lines["pause.audio"]!)
    static let resume = Line(text: VoiceScript.lines["pause.resume"]!)
    static let stopEarly = Line(text: VoiceScript.lines["stop.early"]!)
    static let discomfort = Line(text: VoiceScript.lines["stop.unwell"]!, priority: .stop)
    static let finish = Line(text: "今天练完了，辛苦了。歇一歇，喝口水。")
    /// Most exercises were skipped, so it thanks without saying the workout is finished.
    static let finishShort = Line(text: "今天辛苦了。歇一歇，喝口水。")
    static let skipped = "好，这个不做了。"
    static let place = Line(text: VoiceScript.lines["place.check"]!)

    static let body = Line(text: VoiceScript.lines["body.check"]!)
    static let restEarly = Line(text: VoiceScript.lines["rest.early"]!)

    /// Said on the pause screen, where nothing moves on until they ask.
    static func skippedWhilePaused(_ place: String) -> Line { Line(text: skipped + place + "。想接着练，就按蓝色的按钮。") }

    static func undo(_ phase: Interval.Phase) -> Line {
        if case let .work(_, exercise) = phase, ExerciseGuide.of(exercise).bothSides {
            return Line(text: VoiceScript.lines["undo.right"]!)
        }
        return Line(text: VoiceScript.lines["undo.again"]!)
    }

    /// `second` is whole seconds since the interval began. `afterSkip` drops the leading "好，停。".
    static func line(for phase: Interval.Phase, second: Int, next: Exercise?, addressPrefix: String,
                     afterSkip: Bool = false, duration: Int? = nil, putDown: Bool = false, moves: [SmallMove]? = nil) -> Line? {
        let stop = afterSkip ? "" : "好，停。"
        let nextGuide = next.map(ExerciseGuide.of)
        if case .transition = phase, second == (duration ?? 15) - 3 { return Line(text: "三、二、一。") }
        if case .preparation = phase, second == 42, next?.dose != nil {
            return Line(text: "跟着节奏，别憋气。不赶次数，累了就歇。")
        }
        if let moves, moves.indices.contains(second / SmallMove.seconds) {
            return moves[second / SmallMove.seconds].spoken(second % SmallMove.seconds).map { Line(text: $0) }
        }
        if case .rest = phase, let next, SupportedMove(rawValue:next.id) != nil {
            if second == 0 { return Line(text:"第一轮结束，坐下歇一歇。") }
            if second == 30 { return Line(text:next.name+"。"+next.guide.spokenSetup) }
            return second == 42 ? Line(text:"三、二、一。") : nil
        }
        if case .rest = phase, second == 0, next?.id == "tandem" {
            return Line(text: "第一轮结束，坐下歇一歇。站不稳就结束今天的练习。")
        }
        if case .cooldown = phase, second == 0 {
            return Line(text: "先放稳哑铃，空手慢慢走一走。")
        }
        if case .transition = phase, second == 0, let nextGuide, next?.dose != nil {
            let finish = putDown ? "先放稳哑铃。" : "慢慢收好。"
            return Line(text: finish + "下一个，" + nextGuide.name + "。" + nextGuide.spokenSetup)
        }
        if case .rest = phase, second == 0 { return Line(text: "先放稳哑铃。第一轮结束，坐下歇一歇。") }
        switch (phase, second) {
        case (.preparation, 0):
            return Line(text: "\(addressPrefix)咱们开始了。能听清我说话吗？听不清，就按手机侧面的音量键。")
        case (.preparation, 15):
            return Line(text: "练的时候，如果胸口痛、喘不上气、头晕，或者关节特别疼，马上停下来。", priority: .safety)
        case (.preparation, 30): return Line(text: "用力到有点累，还能说完整的话，就正好。")
        case (.preparation, 42): return Line(text: "别憋气。做不动就歇着，没关系。")
        case (.preparation, 53): return Line(text: "站起来，咱们先热热身。")

        case (.warmup, 0): return Line(text: "先原地踏步，慢慢来。")
        case (.warmup, 150):
            guard let nextGuide else { return nil }
            return Line(text: "热身做完了。第一个动作，\(nextGuide.name)。\(nextGuide.spokenSetup)")
        case (.warmup, 162), (.rest, 42): return Line(text: "三、二、一。")

        case let (.work(_, exercise), second):
            if let move = SupportedMove(rawValue:exercise.id) { return move.moment(second)?.cue.map { Line(text:$0) } }
            if let dose = exercise.dose {
                return dose.moment(at: second)?.cue.map { Line(text: $0) }
            }
            let guide = ExerciseGuide.of(exercise)
            if guide.bothSides {
                switch second {
                case 0: return Line(text: "开始，先练右边。")
                case 3: return Line(text: guide.spokenAmount)
                case 10: return Line(text: guide.spokenHint)
                case 20: return Line(text: "换左边。")
                case 25: return Line(text: "左边，开始。")
                case 40: return Line(text: "还有五秒。")
                default: return nil
                }
            }
            switch second {
            case 0: return Line(text: "开始。")
            case 2: return Line(text: guide.spokenAmount)
            case 12: return Line(text: guide.spokenHint)
            case 25: return Line(text: "别憋气，做够了就歇一歇。")
            case 35: return Line(text: "还有十秒。")
            default: return nil
            }

        case (.transition, 0):
            guard let nextGuide else { return Line(text: stop) }
            return Line(text: "\(stop)下一个，\(nextGuide.name)。\(nextGuide.spokenSetup)")

        case (.rest, 15): return Line(text: "要是觉得不舒服，就点暂停。")
        case (.rest, 30):
            guard let nextGuide else { return nil }
            return Line(text: "还有一轮，动作一样。先做\(nextGuide.name)，\(nextGuide.spokenSetup)")


        case (.warmup, _), (.cooldown, _):
            guard second % SmallMove.seconds == 0, let moves = SmallMove.moves(in: phase),
                  second / SmallMove.seconds < moves.count else { return nil }
            let step = second / SmallMove.seconds
            if phase == .cooldown, step == moves.count - 1 {
                return Line(text: "坐下来，慢慢吸气，慢慢呼气。")
            }
            return Line(text: "接下来，\(moves[step].name)。")
        default: return nil
        }
    }
}
