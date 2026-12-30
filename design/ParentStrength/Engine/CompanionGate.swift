import Foundation

enum SupportedMove: String, Codable {
    case toeTaps, sideSteps

    var exercise: Exercise {
        let title = self == .toeTaps ? "脚尖点地" : "扶桌侧步"
        let setup = self == .toeTaps ? "双手扶稳桌子，脚尖点一下旁边，再收回" : "双手沿固定的长桌边滑动，小步来回，脚别交叉"
        return Exercise(id:rawValue,version:1,name:title,target:"最多 45 秒",pattern:.balance,
                        equipment:[.table],contraindications:[],easier:"tandem",harder:"review",
                        guide:ExerciseGuide(name:title,amount:"最多 45 秒",hint:setup,setup:setup,
                            spokenAmount:"最多四十五秒。",spokenHint:setup,spokenSetup:setup+"。",image:nil,mirrorOnSwitch:false))
    }

    func moment(_ t: Int) -> Dose.Moment? {
        guard (0..<45).contains(t) else { return nil }
        let word: String
        let speak: Bool
        switch self {
        case .toeTaps:
            word = (20..<25).contains(t) ? "扶稳，换脚" : t%5 >= 3 ? "收回来" : t < 20 ? "右脚点旁边" : "左脚点旁边"
            speak = t%5 == 0 || (t%5 == 3 && t != 23)
        case .sideSteps:
            word = t >= 40 ? "站稳" : t%10 >= 8 ? "停住" : t%20 < 10 ? "往右一小步" : "往左一小步"
            speak = t%10 == 0 || t%10 == 4 || t%10 == 8
        }
        return .init(side:nil,hint:word,cue:speak ? word : nil,remaining:45-t,action:word)
    }
}

extension SessionProgram {
    var balanceIndex: Int? {
        intervals.firstIndex {
            if case let .work(2, e) = $0.phase { return e.pattern == .balance }
            return false
        }
    }

    var supported: SupportedMove? {
        guard let index = balanceIndex, case let .work(2,e) = intervals[index].phase else { return nil }
        return SupportedMove(rawValue:e.id)
    }

    func replacingBalance(_ move: SupportedMove?) -> Self {
        guard let move, plan.version >= 4, let index = balanceIndex,
              case let .work(2,e) = intervals[index].phase, e.id == "tandem",
              intervals.reduce(0, { $0+$1.seconds }) == 1380,
              move != .sideSteps || plan.id == "B" else { return self }
        var copy = intervals
        copy[index] = Interval(phase:.work(round:2,exercise:move.exercise),seconds:45)
        return SessionProgram(format:format,plan:plan,intervals:copy,states:states,loads:loads)
    }
}

extension WorkoutSession {
    var completedSupport: SupportedMove? {
        guard endReason == .completed, endedAt != nil, !restedEarly, skippedCount == 0,
              skippedExercises.isEmpty, checkIn?.completion == .full,
              checkIn?.discomforts == [CheckIn.Discomfort.none] else { return nil }
        return program?.supported
    }
}

// A local skill confirmation belongs to one profile, never to the phone's other users.
struct CompanionGate: Codable, Equatable {
    var taps: Date?
    var steps: Date?
    var retry: Date?

    func allows(_ move: SupportedMove) -> Bool { taps != nil && (move == .toeTaps || steps != nil) }

    mutating func revoke(_ move: SupportedMove) {
        steps = nil
        if move == .toeTaps { taps = nil }
    }

    mutating func answer(_ move: SupportedMove, stable: Bool, now: Date = .now) {
        if stable {
            if move == .toeTaps { taps = now }
            else if taps != nil { steps = now }
            retry = nil
        } else {
            revoke(move)
            retry = Calendar.current.date(byAdding:.day,value:7,to:now)
        }
    }

    func candidate(for person: Person, program: SessionProgram, now: Date = .now) -> SupportedMove? {
        guard person.profileID != nil, program.plan.version >= 4,
              program.intervals.reduce(0, { $0+$1.seconds }) == 1380 else { return nil }
        let waiting = (retry ?? .distantPast) > now
        guard let taps else { return waiting ? nil : .toeTaps }
        guard program.plan.id == "B", !waiting else { return .toeTaps }
        let visits = (person.sessions ?? []).filter { $0.startedAt > taps && $0.completedSupport == .toeTaps }
        return steps != nil || visits.count >= 2 ? .sideSteps : .toeTaps
    }

    static func read(_ person: Person, defaults: UserDefaults = .standard, now: Date = .now) -> Self {
        guard let id = person.profileID, let data = defaults.data(forKey:"support."+id.uuidString),
              let value = try? JSONDecoder().decode(Self.self,from:data),
              (value.taps ?? .distantPast) <= now, (value.steps ?? .distantPast) <= now,
              value.steps == nil || (value.taps != nil && value.steps! >= value.taps!) else { return Self() }
        if let taps = value.taps {
            if (person.stoppedBeforeTrainingAt ?? .distantPast) > taps { return Self() }
            for session in person.sessions ?? [] where session.startedAt >= taps {
                if session.endReason == .discomfort || session.checkIn?.discomforts.isDisjoint(with:CheckIn.Discomfort.redFlags) == false { return Self() }
            }
        }
        return value
    }

    func save(_ person: Person, defaults: UserDefaults = .standard) {
        if let id = person.profileID { defaults.set(try? JSONEncoder().encode(self),forKey:"support."+id.uuidString) }
    }
}
