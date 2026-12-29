struct SkippedExercise: Codable, Equatable {
    let round: Int
    let name: String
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
            skippedExercises.append(SkippedExercise(round: round, name: exercise.name))
        }
        skippedCount += 1
        next()
    }

    mutating func stop() {
        index = intervals.count
        remaining = .zero
        state = .finished
    }

    mutating func advance(by elapsed: Duration) {
        guard state == .running, elapsed > .zero else { return }
        var delta = elapsed
        while delta >= remaining {
            delta -= remaining
            next()
            if state == .finished { return }
        }
        remaining -= delta
    }

    private mutating func next() {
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
    }

    var snapshot: Snapshot {
        Snapshot(index: index, remaining: remaining, skippedCount: skippedCount, skippedExercises: skippedExercises)
    }

    /// Returns false and changes nothing if the snapshot does not fit this plan.
    @discardableResult
    mutating func restore(_ saved: Snapshot, as newState: State) -> Bool {
        guard intervals.indices.contains(saved.index), saved.remaining > .zero,
              saved.remaining <= .seconds(intervals[saved.index].seconds) else { return false }
        index = saved.index
        remaining = saved.remaining
        skippedCount = saved.skippedCount
        skippedExercises = saved.skippedExercises
        state = newState
        return true
    }
}
