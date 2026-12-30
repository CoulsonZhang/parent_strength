import Foundation

extension WorkoutTimer {
    var modern: Bool { intervals.first?.phase == .preparation && intervals.first?.seconds == 20 }

    enum Change { case finish, breathe, watch, ready }
    var change: Change? {
        guard modern, case .transition = current?.phase, upcoming != nil else { return nil }
        return elapsed < 3 ? .finish : countdown > 13 ? .breathe : countdown > 5 ? .watch : .ready
    }
}

enum VoiceScript {
    static let lines = try! JSONDecoder().decode([String:String].self,
        from: Data(contentsOf: Bundle.main.url(forResource: "VoiceLines", withExtension: "json")!))

    /// The voice sample, in setup and in settings. A greeting, never a question out of nowhere.
    static let hello = lines["hello"]!

    // Bucket the early final count at -2 s, then deliver at +800 ms within that
    // bucket. Use workout time so pausing freezes it and skipping cancels it.
    static func offset(_ line: CoachScript.Line, in timer: WorkoutTimer) -> Double {
        line.id == "rep.last" ? 0.8 : 0
    }

    static func latest(_ timer: WorkoutTimer, after before: Double, from minimum: Int) -> CoachScript.Line? {
        let first = max(minimum, Int(before))
        guard first <= timer.elapsed else { return nil }
        for second in (first...timer.elapsed).reversed() {
            guard let candidate = line(timer, second) else { continue }
            let due = Double(second) + offset(candidate, in:timer)
            if due > before && due <= timer.preciseTime { return candidate }
        }
        return nil
    }

    /// After a pause the interrupted repetition starts again, so it is counted again. The last one was announced
    /// before it began, which the pause may have cut off.
    static func restart(_ timer: WorkoutTimer) -> CoachScript.Line? {
        if let line = line(timer, timer.elapsed) { return line }
        guard case let .work(_, exercise) = timer.current?.phase, let reps = exercise.dose?.reps, timer.pace?.rep == reps,
              let text = lines["rep.last"] else { return nil }
        return .init(text: text, id: "rep.last")
    }

    static func line(_ timer: WorkoutTimer, _ t: Int) -> CoachScript.Line? {
        guard let interval = timer.current else { return nil }
        func cue(_ key: String?, safety: Bool = false) -> CoachScript.Line? {
            guard let key, let text = lines[key] else { return nil }
            return .init(text: text, priority: safety ? .safety : .normal, id: key)
        }
        switch interval.phase {
        case .preparation: return cue([0:"ready.1", 14:"ready.2"][t], safety: t == 0)
        case .warmup:
            // Every move: at 0 watch, and where to stand; at 5 来, join in. After that each line starts with the
            // figure's own movement in WindowMotion.json, so the voice never asks for one thing and shows another.
            return cue([0:"warm.march", 5:"warm.march.go", 10:"warm.effort",
                        30:"warm.finger.0", 35:"warm.finger.1", 42:"warm.finger.2", 52:"warm.finger.3",
                        60:"warm.shift.0", 65:"warm.shift.1", 69:"warm.center", 71:"warm.shift.3", 75:"warm.center",
                        77:"warm.shift.2", 81:"warm.center", 83:"warm.shift.3", 87:"warm.shift.4",
                        90:"warm.hinge", 95:"warm.hinge.go", 98:"wall.back", 103:"wall.up",
                        120:"warm.stand", 125:"warm.stand.go", 128:"stand.up", 131:"stand.down"][t])
        case .rest: return cue([0:"rest.1", 15:"rest.2"][t])
        case .cooldown:
            let key = interval.moves?[t / 30].motion ?? ""
            let start = ["calfStretch.right":"calf.right","calfStretch.left":"calf.left",
                         "seatedHamstring.right":"ham.right","seatedHamstring.left":"ham.left",
                         "neckBackStretch":"reach","chestOpen":"chest"][key]
            return cue(t % 30 == 0 ? start : [12:"breath",25:"ease"][t % 30])
        case .transition:
            guard let next = timer.upcoming else { return cue(t == 0 ? (timer.coolsDownStanding ? "cool.table" : "cool.sit") : nil) }
            let left = interval.seconds - t
            let stem = ["chairStand":"stand","wallPush":"push","wallHinge":"wall","heelRaise":"heel"][next.id] ?? next.id
            if t == 0 {
                if timer.previousWasWeighted { return cue("change.putdown", safety:true) }
                if timer.intervals[timer.index-1].phase == .rest { return nil }
                return cue("change.done")
            }
            let supported = SupportedMove(rawValue: next.id) != nil
            if t == 3 { return cue(supported ? "tandem.walk" : stem+".walk") }
            if left == 13 { return cue(stem+".next") ?? .init(text:"下一个，"+next.name+"。先看，别跟。") }
            // The wall push is said a second sooner, while the figure still leans in. See changePose.
            if left == (next.id == "wallPush" ? 10 : 9) {
                return cue(stem+".tip", safety:supported || ["heel","tandem"].contains(stem))
            }
            if left == 5 { return cue(supported ? "heel.set" : stem+".set") }
            if (1...3).contains(left) { return cue("count.\(4-left)") }
            return nil
        case let .work(_, exercise):
            if let move = SupportedMove(rawValue:exercise.id) {
                return move.moment(t)?.cue.map { .init(text:$0) }
            }
            guard let dose = exercise.dose, let moment = dose.moment(at:t) else { return nil }
            if moment.side == .switching {
                return cue(t == dose.sideSeconds ? (exercise.id == "row" ? "row.switch" : "tandem.switch") : nil, safety:true)
            }
            let offset = moment.side == .left ? t - dose.sideSeconds - dose.switchSeconds : t
            if dose.movement == .tandem {
                return cue(offset == 0 ? (moment.side == .left ? "tandem.left" : "go") : offset == 6 ? "breath" : nil)
            }
            guard let rep = moment.rep else { return nil }
            let beat = offset % dose.secondsPerRep
            let last = rep == dose.reps
            if rep + 1 == dose.reps && beat == dose.secondsPerRep - 2 { return cue("rep.last") }
            if beat == 0 { return last ? nil : cue("rep.\(rep)") }
            guard rep <= 2 || last else { return nil }
            switch dose.movement {
            case .stand: return cue([1:"stand.up", 2:last ? "stand.end" : rep == 1 ? "stand.down4" : "stand.down"][beat])
            case .push: return cue([1:"push.in",5:"push.out"][beat])
            case .row: return cue([1:"row.pull",2:"row.down"][beat])
            case .hinge: return cue([1:"wall.back",4:"wall.up"][beat])
            case .raise: return cue([1:"heel.up",2:"heel.hold",4:"heel.down"][beat])
            default: return nil
            }
        }
    }
}
