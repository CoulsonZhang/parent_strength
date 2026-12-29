import Foundation
import Observation
import SwiftData

/// Connects the engine timer, voice script and stored session to the workout screens.
@MainActor
@Observable
final class WorkoutController {
    enum Stage: Equatable { case training, paused, confirmingEnd, resuming }
    enum PauseReason { case tapped, left, audioLost }
    enum Outcome { case checkIn, nothingRecorded, discomfort, expired(recorded: Bool) }

    let role: Person.Role
    let person: Person
    private(set) var timer = WorkoutTimer()
    private(set) var stage = Stage.training
    private(set) var pauseReason = PauseReason.tapped
    private(set) var session: WorkoutSession?
    private(set) var outcome: Outcome?
    private(set) var saveFailed = false
    private(set) var canUndo = false
    var resumeCount: Int { Int((resumeLeft / .seconds(1)).rounded(.up)) }

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let say: (CoachScript.Line) -> Void
    @ObservationIgnored private let hush: () -> Void
    @ObservationIgnored private var startedAt = Date()
    @ObservationIgnored private var activeTime: Duration? = .zero
    @ObservationIgnored private var startTimeZoneID: String? = TimeZone.current.identifier
    @ObservationIgnored private var pausedAt = Date()
    @ObservationIgnored private var lastTick = ContinuousClock.now
    @ObservationIgnored private var undoPoint: WorkoutTimer.Snapshot?
    @ObservationIgnored private var undoLeft = Duration.zero
    @ObservationIgnored private var quietUntil = 0
    @ObservationIgnored private var pendingOutcome: Outcome?
    private var resumeLeft = Duration.zero

    init(role: Person.Role, context: ModelContext, boundPerson: Person? = nil, defaults: UserDefaults = .standard,
         say: @escaping (CoachScript.Line) -> Void, hush: @escaping () -> Void) {
        self.role = role
        self.context = context
        self.defaults = defaults
        self.say = say
        self.hush = hush
        person = boundPerson ?? Person.find(role, in: context)
    }

    private(set) var program: SessionProgram?
    func prepare(symptomsResolved: Bool = false) throws {
        guard timer.state == .ready else { return }
        guard person.hasAnsweredAgeQuestion else { throw WorkoutPlan.Failure.reviewRequired }
        let selection = try person.nextProgram(symptomsResolved: symptomsResolved)
        program = selection
        timer = WorkoutTimer(intervals: selection.intervals)
    }

    func start() {
        if program == nil { try? prepare() }
        guard person.hasAnsweredAgeQuestion, program != nil else { return }
        guard timer.state == .ready else { return }
        startedAt = .now
        lastTick = .now
        timer.start()
        announce(second: 0)
        store()
    }

    /// Returns to the paused screen of an interrupted workout. False if it no longer fits the plan.
    func restore(_ progress: WorkoutProgress) -> Bool {
        guard timer.state == .ready, progress.role == role,
              progress.profileID == nil || progress.profileID == person.profileID else { return false }
        let selection = progress.program ?? BeginnerV1.program
        guard selection.isPlayable else { return false }
        var restored = WorkoutTimer(intervals: selection.intervals)
        guard restored.restore(progress.timer, as: .paused) else { return false }
        if let id = progress.sessionID {
            guard let record = try? context.fetch(FetchDescriptor<WorkoutSession>()).first(where: { $0.sessionID == id }),
                  record.person == person, record.endedAt == nil,
                  record.program == progress.program || (record.program == nil && selection == BeginnerV1.program)
            else { return false }
            session = record
        }
        program = selection
        timer = restored
        startedAt = progress.startedAt
        activeTime = progress.activeTime
        startTimeZoneID = progress.startTimeZoneID
        pausedAt = progress.savedAt
        pauseReason = .left
        stage = .paused
        return true
    }

    // MARK: Time

    func tick() {
        let now = ContinuousClock.now
        let delta = lastTick.duration(to: now)
        lastTick = now
        // The app was suspended without telling us. Wait for the user instead of jumping ahead.
        if delta > .seconds(5), stage == .training || stage == .resuming {
            pause(.left)
        } else {
            advance(by: delta)
        }
    }

    func advance(by delta: Duration) {
        guard outcome == nil, pendingOutcome == nil else { return }
        if stage == .resuming { return countIn(delta) }
        guard stage == .training, timer.state == .running else { return }

        let oldRest = timer.restUntil
        let oldIndex = timer.index, oldElapsed = timer.elapsed, oldMove = timer.smallMoveIndex
        if delta > .zero, let activeTime {
            let tail = timer.intervals.dropFirst(timer.index + 1).reduce(0) { $0 + $1.seconds }
            self.activeTime = activeTime + min(delta, timer.remaining + .seconds(tail))
        }
        timer.advance(by: delta)
        if canUndo {
            undoLeft -= delta
            if undoLeft <= .zero { clearUndo() }
        }
        if timer.state == .finished { return end(.completed) }

        let changed = timer.index != oldIndex
        if changed { quietUntil = 0 }
        else if let oldRest { quietUntil = oldRest }
        // Speak only the latest line that became due.
        let first = changed ? 0 : oldElapsed + 1
        if first <= timer.elapsed {
            for second in (first...timer.elapsed).reversed() where second >= quietUntil {
                if announce(second: second) { break }
            }
        }
        if changed || timer.smallMoveIndex != oldMove || oldRest != timer.restUntil
            || (first <= timer.elapsed && timer.pace?.cue != nil && timer.restUntil == nil) { store() }
    }

    private func countIn(_ delta: Duration) {
        let before = resumeCount
        resumeLeft -= delta
        guard resumeLeft > .zero else {
            resumeLeft = .zero
            stage = .training
            timer.resume()
            if timer.elapsed == 0 && timer.pace == nil { announce(second: 0) }
            return
        }
        if resumeCount != before, let word = [3: "\u{4e09}", 2: "\u{4e8c}", 1: "\u{4e00}"][resumeCount] {
            say(.init(text: word))
        }
    }

    // MARK: Controls

    func pause(_ reason: PauseReason = .tapped) {
        guard outcome == nil, stage == .training || stage == .resuming, timer.state != .finished else { return }
        let wasTraining = stage == .training
        timer.pause()
        stage = .paused
        pauseReason = reason
        if wasTraining { pausedAt = .now }
        switch reason {
        case .tapped: say(CoachScript.pause)
        case .audioLost: say(CoachScript.audioLost)
        case .left: hush()
        }
        store()
    }

    func resume() {
        guard person.hasAnsweredAgeQuestion, stage == .paused || stage == .confirmingEnd, !expireIfNeeded() else { return }
        resumeLeft = .seconds(5)
        lastTick = .now
        stage = .resuming
        say(CoachScript.resume)
    }

    func restEarly() {
        guard stage == .training, timer.restUntil == nil else { return }
        timer.restEarly()
        guard let end = timer.restUntil else { return }
        session?.restedEarly = true
        quietUntil = end
        say(.init(text: "慢慢收好，歇一歇。"))
        store()
    }

    func skip() {
        guard stage == .training, timer.canSkip, let current = timer.current else { return }
        var point = timer.snapshot
        point.restUntil = nil
        if let step = timer.smallMoveIndex {
            let end = current.seconds - (step + 1) * SmallMove.seconds
            point.remaining = .seconds(end + SmallMove.seconds)
            timer.advance(by: timer.remaining - .seconds(end))
        } else {
            point.remaining = .seconds(current.seconds)
            timer.skip()
        }
        quietUntil = 0
        if timer.state == .finished { return end(.completed) }
        undoPoint = point
        undoLeft = .seconds(15)
        canUndo = true
        if let phase = timer.current?.phase,
           let line = CoachScript.line(for: phase, second: timer.elapsed, next: timer.upcoming,
                                       addressPrefix: person.addressPrefix, afterSkip: true, putDown: timer.previousWasWeighted) {
            say(.init(text: CoachScript.skipped + line.text))
        }
        store()
    }

    func undoSkip() {
        guard stage == .training, canUndo, let undoPoint, timer.restore(undoPoint, as: .running),
              let phase = timer.current?.phase else { return }
        clearUndo()
        // Let this sentence finish before the regular lines continue.
        if timer.pace != nil {
            quietUntil = 0
            announce(second: 0)
        } else {
            quietUntil = timer.elapsed + 6
            say(CoachScript.undo(phase))
        }
        store()
    }

    func askToEnd() { if stage == .paused { stage = .confirmingEnd } }

    func endEarly() {
        guard outcome == nil else { return }
        say(CoachScript.stopEarly)
        end(.stopped)
    }

    func reportDiscomfort() {
        guard outcome == nil else { return }
        say(CoachScript.discomfort)
        end(.discomfort)
    }

    /// More than 30 minutes away: the body has cooled down, so do not continue.
    @discardableResult
    func expireIfNeeded(now: Date = .now) -> Bool {
        guard outcome == nil, stage == .paused || stage == .confirmingEnd,
              now.timeIntervalSince(pausedAt) > WorkoutProgress.limit else { return false }
        end(.expired)
        return true
    }

    func toggleImages() {
        person.showExerciseImages.toggle()
        try? context.save()
    }

    // MARK: Records

    private func clearUndo() {
        undoPoint = nil
        canUndo = false
    }

    @discardableResult
    private func announce(second: Int) -> Bool {
        guard let phase = timer.current?.phase,
              let line = CoachScript.line(for: phase, second: second, next: timer.upcoming, addressPrefix: person.addressPrefix, duration: timer.current?.seconds,
                                          putDown: timer.previousWasWeighted)
        else { return false }
        say(line)
        return true
    }

    private func store() {
        if session == nil, timer.hasReachedRoundOne {
            let record = WorkoutSession(person: person, startedAt: startedAt, program: program)
            record.startTimeZoneID = startTimeZoneID
            context.insert(record)
            session = record
        }
        session?.skippedCount = timer.skippedCount
        session?.skippedExercises = timer.skippedExercises
        try? context.save()
        WorkoutProgress(role: role, timer: timer.snapshot, sessionID: session?.sessionID, startedAt: startedAt,
                        savedAt: stage == .training ? .now : pausedAt,
                        activeTime: activeTime, startTimeZoneID: startTimeZoneID,
                        program: program, profileID: person.profileID).save(to: defaults)
    }

    private func end(_ reason: WorkoutSession.EndReason) {
        if reason == .completed { say(CoachScript.finish) }
        guard let session else {
            WorkoutProgress.clear(from: defaults)
            outcome = switch reason {
            case .discomfort: .discomfort
            case .expired: .expired(recorded: false)
            default: .nothingRecorded
            }
            return
        }
        session.endedAt = reason == .expired ? pausedAt : .now
        session.endReason = reason
        session.activeSeconds = activeTime.map { Int($0.components.seconds) }
        session.skippedCount = timer.skippedCount
        session.skippedExercises = timer.skippedExercises
        pendingOutcome = switch reason {
        case .discomfort: .discomfort
        case .expired: .expired(recorded: true)
        default: .checkIn
        }
        retrySave()
    }

    func retrySave() {
        guard let result = pendingOutcome else { return }
        do {
            try context.save()
            WorkoutProgress.clear(from: defaults)
            saveFailed = false
        } catch {
            saveFailed = true
            // Never keep the emergency screen behind a storage problem.
            guard case .discomfort = result else { return }
        }
        pendingOutcome = nil
        outcome = result
    }

    /// Completion choice preselected from what was actually done.
    var suggestedCompletion: CheckIn.Completion {
        var total = 0, reached = 0
        for (position, interval) in timer.intervals.enumerated() {
            guard case .work = interval.phase else { continue }
            total += 1
            if position < timer.index { reached += 1 }
        }
        let done = reached - timer.skippedExercises.count
        return done >= total && session?.restedEarly != true ? .full : done * 2 >= total ? .partial : .stopped
    }

}
