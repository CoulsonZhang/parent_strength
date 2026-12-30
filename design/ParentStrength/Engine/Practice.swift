import Foundation

enum PracticeStage {
    case introduction, weekThree, ongoing

    var minutes: Int { self == .introduction ? 18 : 23 }
    var transition: Int { self == .introduction ? 15 : 18 }
    var hinge: String { self == .ongoing ? "hinge" : "wallHinge" }
}

// One count per second for planning. All targets are optional practice ceilings.
struct Dose: Codable, Equatable {
    enum Movement: String, Codable {
        case stand, push, row, hinge, raise, stationary, tandem

        var beats: [(word: String, seconds: Int)] {
            switch self {
            case .stand: [("起", 2), ("慢坐", 4), ("停", 1)]
            case .push: [("靠近", 4), ("停", 1), ("推开", 4)]
            case .row: [("拉", 2), ("慢放", 4)]
            case .hinge: [("向后", 4), ("站直", 2)]
            case .raise: [("踮起", 4), ("停住", 2), ("慢落", 4)]
            case .stationary, .tandem: []
            }
        }
    }

    let movement: Movement
    let reps: Int?
    let switchSeconds: Int

    // Missing on stored v1–4 doses. Keep their original beat map and hold length.
    let cadence: Int?
    var beats: [(word: String, seconds: Int)] {
        guard cadence != nil else { return movement.beats }
        switch movement {
        case .push: return [("靠近",4), ("停",1), ("推开",2)]
        case .raise: return [("踮起",2), ("停住",2), ("慢落",4)]
        default: return movement.beats
        }
    }

    init(_ movement: Movement, stage: PracticeStage, modern: Bool = false) {
        cadence = modern ? (stage == .introduction ? 15 : 20) : nil
        self.movement = movement
        reps = movement.beats.isEmpty ? nil : stage == .introduction ? 5 : 8
        switch movement {
        case .stationary, .tandem: switchSeconds = 5
        case .row: switchSeconds = stage == .introduction ? 5 : 8
        default: switchSeconds = 0
        }
    }

    var secondsPerRep: Int { beats.reduce(0) { $0 + $1.seconds } }
    var sideSeconds: Int { reps.map { $0 * secondsPerRep } ?? cadence ?? 20 }
    var seconds: Int { switchSeconds == 0 ? sideSeconds : 2 * sideSeconds + switchSeconds }
    var target: String {
        let prefix = switchSeconds == 0 ? "" : "每边"
        return prefix + (reps.map { "最多 \($0) 次" } ?? "最多 \(sideSeconds) 秒")
    }

    enum Side: String { case right = "右边", switching = "换左边", left = "左边" }

    struct Moment: Equatable {
        let side: Side?
        let hint: String
        let cue: String?
        let remaining: Int
        /// Which repetition the voice is counting, and what to do now. Nil when the move is timed.
        var rep: Int?
        var action: String?
    }

    /// The spoken word, written out for the screen.
    static func shown(_ word: String) -> String {
        ["起": "站起来", "慢坐": "慢慢坐下", "停": "停一下", "靠近": "慢慢靠近", "推开": "慢慢推开", "拉": "往后拉", "慢放": "慢慢放下",
         "向后": "屁股向后", "踮起": "慢慢踮起", "停住": "停住", "慢落": "慢慢落下"][word] ?? word
    }

    // Both the visible count and speech are derived from the saved interval cursor.
    func moment(at second: Int) -> Moment? {
        guard (0..<seconds).contains(second) else { return nil }
        if (sideSeconds..<(sideSeconds + switchSeconds)).contains(second) {
            if movement == .tandem {
                return Moment(side: .switching, hint: "扶稳，慢慢换脚",
                              cue: second == sideSeconds ? "手别离桌，慢慢换脚。" : nil,
                              remaining: sideSeconds + switchSeconds - second)
            }
            return Moment(side: .switching, hint: "放稳哑铃，再换手",
                          cue: second == sideSeconds ? "放稳哑铃，再换左边。" : nil,
                          remaining: sideSeconds + switchSeconds - second)
        }
        let left = second >= sideSeconds
        let side: Side? = switchSeconds == 0 ? nil : left ? .left : .right
        let elapsed = left ? second - sideSeconds - switchSeconds : second
        let remaining = sideSeconds - elapsed
        if movement == .tandem {
            let foot = left ? "左脚在前" : "右脚在前"
            let cue = elapsed == 0 ? "双手扶稳，" + foot + "。" : elapsed == 10 ? "看前面，慢慢呼吸。" : nil
            return Moment(side: side, hint: foot, cue: cue, remaining: remaining, action: foot)
        }
        guard let reps else {
            let cue = elapsed == 0 ? "\(side?.rawValue ?? "")，原地站稳。" : elapsed == 10 ? "放松肩膀，自然呼吸。" : nil
            return Moment(side: side, hint: "原地站稳，自然呼吸", cue: cue, remaining: remaining)
        }
        let rep = elapsed / secondsPerRep + 1
        var offset = elapsed % secondsPerRep
        for (index, beat) in beats.enumerated() {
            if offset < beat.seconds {
                let count = index == 0 ? "\(rep)，" : ""
                return Moment(side: side, hint: "\(rep) / \(reps) · \(beat.word)",
                              cue: offset == 0 ? count + beat.word : nil, remaining: remaining,
                              rep: rep, action: Self.shown(beat.word))
            }
            offset -= beat.seconds
        }
        return nil
    }
}
