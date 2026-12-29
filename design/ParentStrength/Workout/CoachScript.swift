/// The voice script in UX-DESIGN 6.2. Pure text and timing, delivered through CuePlanner.Event.line.
enum CoachScript {
    struct Line: Equatable {
        let text: String
        var priority = CuePlanner.Priority.normal
    }

    static let pause = Line(text: "\u{505c}\u{4e0b}\u{4e86}\u{ff0c}\u{6b47}\u{4e00}\u{4f1a}\u{513f}\u{3002}\u{4e0d}\u{8212}\u{670d}\u{ff0c}\u{5c31}\u{6309}\u{7ea2}\u{6846}\u{7684}\u{6309}\u{94ae}\u{3002}")
    static let audioLost = Line(text: "\u{58f0}\u{97f3}\u{65ad}\u{5f00}\u{4e86}\u{ff0c}\u{5148}\u{505c}\u{4e00}\u{4e0b}\u{3002}")
    static let resume = Line(text: "\u{7ad9}\u{597d}\u{ff0c}\u{9a6c}\u{4e0a}\u{7ee7}\u{7eed}\u{3002}")
    static let stopEarly = Line(text: "\u{597d}\u{ff0c}\u{4eca}\u{5929}\u{5c31}\u{5230}\u{8fd9}\u{3002}\u{80fd}\u{6765}\u{7ec3}\u{5c31}\u{5f88}\u{597d}\u{3002}")
    static let discomfort = Line(text: "\u{9a6c}\u{4e0a}\u{505c}\u{4e0b}\u{ff0c}\u{5750}\u{7a33}\u{3002}\u{80f8}\u{53e3}\u{75db}\u{3001}\u{5598}\u{4e0d}\u{4e0a}\u{6c14}\u{ff0c}\u{9a6c}\u{4e0a}\u{6253}\u{4e00}\u{4e8c}\u{96f6}\u{3002}", priority: .stop)
    static let finish = Line(text: "\u{4eca}\u{5929}\u{7ec3}\u{5b8c}\u{4e86}\u{ff0c}\u{8f9b}\u{82e6}\u{4e86}\u{3002}\u{6b47}\u{4e00}\u{6b47}\u{ff0c}\u{559d}\u{53e3}\u{6c34}\u{3002}")
    /// Most exercises were skipped, so it thanks without saying the workout is finished.
    static let finishShort = Line(text: "今天辛苦了。歇一歇，喝口水。")
    static let skipped = "\u{597d}\u{ff0c}\u{8fd9}\u{4e2a}\u{4e0d}\u{505a}\u{4e86}\u{3002}"
    static let place = Line(text: "\u{5148}\u{51c6}\u{5907}\u{597d}\u{8fd9}\u{51e0}\u{6837}\u{3002}\u{6905}\u{5b50}\u{9760}\u{5899}\u{653e}\u{7a33}\u{3002}\u{7a7f}\u{9632}\u{6ed1}\u{7684}\u{978b}\u{3002}\u{54d1}\u{94c3}\u{548c}\u{6c34}\u{653e}\u{5728}\u{684c}\u{4e0a}\u{3002}")

    static func undo(_ phase: Interval.Phase) -> Line {
        if case let .work(_, exercise) = phase, ExerciseGuide.of(exercise).bothSides {
            return Line(text: "\u{597d}\u{ff0c}\u{9000}\u{56de}\u{6765}\u{ff0c}\u{518d}\u{505a}\u{4e00}\u{6b21}\u{3002}\u{5148}\u{7ec3}\u{53f3}\u{8fb9}\u{3002}")
        }
        return Line(text: "\u{597d}\u{ff0c}\u{9000}\u{56de}\u{6765}\u{ff0c}\u{518d}\u{505a}\u{4e00}\u{6b21}\u{3002}")
    }

    /// `second` is whole seconds since the interval began. `afterSkip` drops the leading "\u{597d}\u{ff0c}\u{505c}\u{3002}".
    static func line(for phase: Interval.Phase, second: Int, next: Exercise?, addressPrefix: String,
                     afterSkip: Bool = false, duration: Int? = nil, putDown: Bool = false) -> Line? {
        let stop = afterSkip ? "" : "\u{597d}\u{ff0c}\u{505c}\u{3002}"
        let nextGuide = next.map(ExerciseGuide.of)
        if case .transition = phase, second == (duration ?? 15) - 3 { return Line(text: "三、二、一。") }
        if case .preparation = phase, second == 42, next?.dose != nil {
            return Line(text: "跟着节奏，别憋气。不赶次数，累了就歇。")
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
            return Line(text: "\(addressPrefix)\u{54b1}\u{4eec}\u{5f00}\u{59cb}\u{4e86}\u{3002}\u{80fd}\u{542c}\u{6e05}\u{6211}\u{8bf4}\u{8bdd}\u{5417}\u{ff1f}\u{542c}\u{4e0d}\u{6e05}\u{ff0c}\u{5c31}\u{6309}\u{624b}\u{673a}\u{4fa7}\u{9762}\u{7684}\u{97f3}\u{91cf}\u{952e}\u{3002}")
        case (.preparation, 15):
            return Line(text: "\u{7ec3}\u{7684}\u{65f6}\u{5019}\u{ff0c}\u{5982}\u{679c}\u{80f8}\u{53e3}\u{75db}\u{3001}\u{5598}\u{4e0d}\u{4e0a}\u{6c14}\u{3001}\u{5934}\u{6655}\u{ff0c}\u{6216}\u{8005}\u{5173}\u{8282}\u{7279}\u{522b}\u{75bc}\u{ff0c}\u{9a6c}\u{4e0a}\u{505c}\u{4e0b}\u{6765}\u{3002}", priority: .safety)
        case (.preparation, 30): return Line(text: "\u{7528}\u{529b}\u{5230}\u{6709}\u{70b9}\u{7d2f}\u{ff0c}\u{8fd8}\u{80fd}\u{8bf4}\u{5b8c}\u{6574}\u{7684}\u{8bdd}\u{ff0c}\u{5c31}\u{6b63}\u{597d}\u{3002}")
        case (.preparation, 42): return Line(text: "\u{522b}\u{618b}\u{6c14}\u{3002}\u{505a}\u{4e0d}\u{52a8}\u{5c31}\u{6b47}\u{7740}\u{ff0c}\u{6ca1}\u{5173}\u{7cfb}\u{3002}")
        case (.preparation, 53): return Line(text: "\u{7ad9}\u{8d77}\u{6765}\u{ff0c}\u{54b1}\u{4eec}\u{5148}\u{70ed}\u{70ed}\u{8eab}\u{3002}")

        case (.warmup, 0): return Line(text: "\u{5148}\u{539f}\u{5730}\u{8e0f}\u{6b65}\u{ff0c}\u{6162}\u{6162}\u{6765}\u{3002}")
        case (.warmup, 150):
            guard let nextGuide else { return nil }
            return Line(text: "\u{70ed}\u{8eab}\u{505a}\u{5b8c}\u{4e86}\u{3002}\u{7b2c}\u{4e00}\u{4e2a}\u{52a8}\u{4f5c}\u{ff0c}\(nextGuide.name)\u{3002}\(nextGuide.spokenSetup)")
        case (.warmup, 162), (.rest, 42): return Line(text: "\u{4e09}\u{3001}\u{4e8c}\u{3001}\u{4e00}\u{3002}")

        case let (.work(_, exercise), second):
            if let dose = exercise.dose {
                return dose.moment(at: second)?.cue.map { Line(text: $0) }
            }
            let guide = ExerciseGuide.of(exercise)
            if guide.bothSides {
                switch second {
                case 0: return Line(text: "\u{5f00}\u{59cb}\u{ff0c}\u{5148}\u{7ec3}\u{53f3}\u{8fb9}\u{3002}")
                case 3: return Line(text: guide.spokenAmount)
                case 10: return Line(text: guide.spokenHint)
                case 20: return Line(text: "\u{6362}\u{5de6}\u{8fb9}\u{3002}")
                case 25: return Line(text: "\u{5de6}\u{8fb9}\u{ff0c}\u{5f00}\u{59cb}\u{3002}")
                case 40: return Line(text: "\u{8fd8}\u{6709}\u{4e94}\u{79d2}\u{3002}")
                default: return nil
                }
            }
            switch second {
            case 0: return Line(text: "\u{5f00}\u{59cb}\u{3002}")
            case 2: return Line(text: guide.spokenAmount)
            case 12: return Line(text: guide.spokenHint)
            case 25: return Line(text: "\u{522b}\u{618b}\u{6c14}\u{ff0c}\u{505a}\u{591f}\u{4e86}\u{5c31}\u{6b47}\u{4e00}\u{6b47}\u{3002}")
            case 35: return Line(text: "\u{8fd8}\u{6709}\u{5341}\u{79d2}\u{3002}")
            default: return nil
            }

        case (.transition, 0):
            guard let nextGuide else { return Line(text: stop) }
            return Line(text: "\(stop)\u{4e0b}\u{4e00}\u{4e2a}\u{ff0c}\(nextGuide.name)\u{3002}\(nextGuide.spokenSetup)")

        case (.rest, 15): return Line(text: "\u{8981}\u{662f}\u{89c9}\u{5f97}\u{4e0d}\u{8212}\u{670d}\u{ff0c}\u{5c31}\u{70b9}\u{6682}\u{505c}\u{3002}")
        case (.rest, 30):
            guard let nextGuide else { return nil }
            return Line(text: "\u{8fd8}\u{6709}\u{4e00}\u{8f6e}\u{ff0c}\u{52a8}\u{4f5c}\u{4e00}\u{6837}\u{3002}\u{5148}\u{505a}\(nextGuide.name)\u{ff0c}\(nextGuide.spokenSetup)")


        case (.warmup, _), (.cooldown, _):
            guard second % SmallMove.seconds == 0, let moves = SmallMove.moves(in: phase),
                  second / SmallMove.seconds < moves.count else { return nil }
            let step = second / SmallMove.seconds
            if phase == .cooldown, step == moves.count - 1 {
                return Line(text: "\u{5750}\u{4e0b}\u{6765}\u{ff0c}\u{6162}\u{6162}\u{5438}\u{6c14}\u{ff0c}\u{6162}\u{6162}\u{547c}\u{6c14}\u{3002}")
            }
            return Line(text: "\u{63a5}\u{4e0b}\u{6765}\u{ff0c}\(moves[step].name)\u{3002}")
        default: return nil
        }
    }
}
