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

    static func line(_ timer: WorkoutTimer, _ t: Int) -> CoachScript.Line? {
        guard let interval = timer.current else { return nil }
        func cue(_ key: String?, safety: Bool = false) -> CoachScript.Line? {
            guard let key, let text = lines[key] else { return nil }
            return .init(text: text, priority: safety ? .safety : .normal, id: key)
        }
        switch interval.phase {
        case .preparation: return cue([0:"ready.1", 14:"ready.2"][t], safety: t == 0)
        case .warmup:
            return cue([0:"warm.march", 7:"warm.effort", 30:"warm.finger.1", 42:"warm.finger.2",
                        52:"warm.finger.3", 60:"warm.shift.1", 65:"warm.shift.2", 71:"warm.shift.3",
                        77:"warm.shift.2", 83:"warm.shift.3", 87:"warm.shift.4",
                        90:"warm.hinge", 120:"warm.stand"][t])
        case .rest: return cue([0:"rest.1", 15:"rest.2"][t])
        case .cooldown:
            let key = interval.moves?[t / 30].motion ?? ""
            let start = ["calfStretch.right":"calf.right","calfStretch.left":"calf.left",
                         "seatedHamstring.right":"ham.right","seatedHamstring.left":"ham.left",
                         "neckBackStretch":"reach","chestOpen":"chest"][key]
            return cue(t % 30 == 0 ? start : [12:"breath",25:"ease"][t % 30])
        case .transition:
            guard let next = timer.upcoming else { return cue(t == 0 ? "cool.start" : nil) }
            let left = interval.seconds - t
            let stem = ["chairStand":"stand","wallPush":"push","wallHinge":"wall","heelRaise":"heel"][next.id] ?? next.id
            if t == 0 {
                if timer.previousWasWeighted { return cue("change.putdown", safety:true) }
                if timer.intervals[timer.index-1].phase == .rest { return nil }
                return cue("change.done")
            }
            if t == 3 { return cue("change.breathe") }
            if next.id == "row" && t == 7 { return cue("row.next") }
            if left == 13 && next.id != "row" { return cue(stem+".next") ?? .init(text:"下一个，"+next.name+"。") }
            if left == (next.id == "row" ? 13 : 10) { return cue("change.watch") }
            if left == 8 { return cue(stem+".set", safety:["heel","tandem"].contains(stem)) ?? .init(text:next.guide.spokenSetup) }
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
            if beat == 0 { return cue(last ? "rep.last" : "rep.\(rep)") }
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
