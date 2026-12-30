struct SkippedExercise: Codable, Equatable {
    let round: Int
    let name: String
    var exerciseID: String?
}

/// The caller supplies elapsed time so the engine has no clock or UI dependency.
struct WorkoutTimer {
    enum State { case ready, running, paused, finished }

    let intervals: [Interval]
    private(set) var state = State.ready
    private(set) var index = 0
    private(set) var remaining: Duration
    private(set) var skippedCount = 0

    private(set) var skippedExercises: [SkippedExercise] = []

    private(set) var restUntil: Int?
    var pace: Dose.Moment? {
        guard case let .work(_, exercise) = current?.phase else { return nil }
        if let move = SupportedMove(rawValue:exercise.id) { return move.moment(elapsed) }
        return exercise.dose?.moment(at: elapsed)
    }

    mutating func restEarly() {
        guard state == .running || state == .paused, let pace, pace.side != .switching else { return }
        restUntil = elapsed + pace.remaining
    }

    var current: Interval? { index < intervals.count ? intervals[index] : nil }
    var countdown: Int {
        let parts = remaining.components
        return Int(parts.seconds) + (parts.attoseconds > 0 ? 1 : 0)
    }

    init(intervals: [Interval] = BeginnerV1.intervals) {
        precondition(!intervals.isEmpty && intervals.allSatisfy { $0.seconds > 0 })
        self.intervals = intervals
        remaining = .seconds(intervals[0].seconds)
    }

    mutating func start() {
        if state == .ready { state = .running }
    }

    mutating func pause() {
        if state == .running { state = .paused }
    }

    mutating func resume() {
        if state == .paused { state = .running }
    }

    mutating func skip() {
        guard state == .running || state == .paused else { return }
        if case let .work(round, exercise) = current?.phase {
            skippedExercises.append(SkippedExercise(round: round, name: exercise.name, exerciseID: exercise.id))
        }
        skippedCount += 1
        next()
    }

    mutating func stop() {
        index = intervals.count
        remaining = .zero
        state = .finished
    }

    // Each work interval contributes one equal share. Skip preserves only time already guided.
    private(set) var guidedSets = 0.0

    private mutating func credit(_ delta: Duration) {
        guard let current, case .work = current.phase else { return }
        let resting = restUntil.map { remaining - .seconds(current.seconds - $0) } ?? .zero
        guidedSets += max(0, (delta - resting) / .seconds(current.seconds))
    }

    mutating func advance(by elapsed: Duration) {
        guard state == .running, elapsed > .zero else { return }
        var delta = elapsed
        while delta >= remaining {
            credit(remaining)
            delta -= remaining
            next()
            if state == .finished { return }
        }
        credit(delta)
        remaining -= delta
        if let restUntil, self.elapsed >= restUntil { self.restUntil = nil }
    }

    /// Goes back to the start of the interrupted repetition and returns how far that was. Timed holds and rests stay put.
    @discardableResult
    mutating func restartRepetition() -> Duration {
        guard restUntil == nil, let current, case let .work(_, exercise) = current.phase, let dose = exercise.dose,
              let pace, let rep = pace.rep else { return .zero }
        let side = pace.side == .left ? dose.sideSeconds + dose.switchSeconds : 0
        let start = Duration.seconds(current.seconds - side - (rep - 1) * dose.secondsPerRep)
        let back = start - remaining
        guard back > .zero else { return .zero }
        guidedSets = max(0, guidedSets - back / .seconds(current.seconds))
        remaining = start
        return back
    }

    private mutating func next() {
        restUntil = nil
        index += 1
        if let current {
            remaining = .seconds(current.seconds)
        } else {
            remaining = .zero
            state = .finished
        }
    }
}

/// Position in the plan, used to undo a skip and to continue after a relaunch.
extension WorkoutTimer {
    struct Snapshot: Codable, Equatable {
        var index: Int
        var remaining: Duration
        var skippedCount: Int
        var skippedExercises: [SkippedExercise]
        var restUntil: Int?
        var guidedSets: Double?
    }

    var snapshot: Snapshot {
        Snapshot(index: index, remaining: remaining, skippedCount: skippedCount, skippedExercises: skippedExercises, restUntil: restUntil, guidedSets: guidedSets)
    }

    /// Returns false and changes nothing if the snapshot does not fit this plan.
    @discardableResult
    mutating func restore(_ saved: Snapshot, as newState: State) -> Bool {
        guard intervals.indices.contains(saved.index), saved.remaining > .zero,
              saved.remaining <= .seconds(intervals[saved.index].seconds) else { return false }
        if let end = saved.restUntil {
            let interval = intervals[saved.index]
            let second = interval.seconds - Int((saved.remaining / .seconds(1)).rounded(.up))
            guard case let .work(_, exercise) = interval.phase,
                  let pace = SupportedMove(rawValue:exercise.id)?.moment(second) ?? exercise.dose?.moment(at: second), pace.side != .switching,
                  second + pace.remaining == end else { return false }
        }
        let prior = intervals.prefix(saved.index).filter { if case .work = $0.phase { true } else { false } }
        guidedSets = saved.guidedSets ?? Double(max(0, prior.count - saved.skippedExercises.count))
        restUntil = saved.restUntil
        index = saved.index
        remaining = saved.remaining
        skippedCount = saved.skippedCount
        skippedExercises = saved.skippedExercises
        state = newState
        return true
    }
}
