import Foundation
import Observation
import SwiftData

/// Connects the engine timer, voice script and stored session to the workout screens.
@MainActor
@Observable
final class WorkoutController {
    enum Stage: Equatable { case training, paused, confirmingEnd, confirmingUnwell, resuming }
    enum PauseReason { case tapped, left, audioLost }
    enum Outcome { case checkIn, unsaved, nothingRecorded, discomfort, expired(recorded: Bool) }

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
    private var finishOnResume = false
    private var resumeLeft = Duration.zero
    /// The voice says where the repetition starts, once the count-in is over.
    @ObservationIgnored private var restartsCount = false

    init(person: Person, context: ModelContext, defaults: UserDefaults = .standard,
         say: @escaping (CoachScript.Line) -> Void, hush: @escaping () -> Void) {
        self.person = person
        self.context = context
        self.defaults = defaults
        self.say = say
        self.hush = hush
    }

    private(set) var program: SessionProgram?
    func prepare(symptomsResolved: Bool = false, accompanied: SupportedMove? = nil) throws {
        guard timer.state == .ready else { return }
        guard person.mayTrain else { throw WorkoutPlan.Failure.reviewRequired }
        let base = try person.nextProgram(symptomsResolved: symptomsResolved)
        let gate = CompanionGate.read(person, defaults:defaults)
        let candidate = gate.candidate(for:person,program:base)
        var move = candidate.flatMap { gate.allows($0) || accompanied == $0 ? $0 : nil }
        if move == nil && candidate == .sideSteps && gate.taps != nil { move = .toeTaps }
        let selection = base.replacingBalance(move)
        program = selection
        timer = WorkoutTimer(intervals: selection.intervals)
    }

    func start() {
        if program == nil { try? prepare() }
        guard person.mayTrain, program != nil else { return }
        guard timer.state == .ready else { return }
        startedAt = .now
        lastTick = .now
        timer.start()
        announce(second: 0)
        store()
    }

    /// Returns to the paused screen of an interrupted workout. False if it no longer fits the plan.
    func restore(_ progress: WorkoutProgress) -> Bool {
        guard timer.state == .ready, progress.belongs(to: person) else { return false }
        var selection = progress.program ?? BeginnerV1.program
        guard selection.isPlayable else { return false }
        var snapshot = progress.timer
        // Never resume an unconfirmed trial without the helper. Keep elapsed time and all other intervals.
        let fallback = selection.supported.map { !CompanionGate.read(person,defaults:defaults).allows($0) } ?? false
        let balanceIndex = selection.balanceIndex
        if fallback, let balanceIndex {
            var intervals = selection.intervals
            intervals[balanceIndex] = Interval(phase:.work(round:2,exercise:selection.exercises[0]),seconds:45)
            selection = SessionProgram(format:selection.format,plan:selection.plan,intervals:intervals,states:selection.states,loads:selection.loads)
            guard selection.isPlayable else { return false }
            if snapshot.index == balanceIndex { snapshot.restUntil = nil }
        }
        var restored = WorkoutTimer(intervals: selection.intervals)
        guard restored.restore(snapshot, as: .paused) else { return false }
        if fallback && snapshot.index == balanceIndex { restored.skip() }
        if let id = progress.sessionID {
            guard let record = try? context.fetch(FetchDescriptor<WorkoutSession>()).first(where: { $0.sessionID == id }),
                  record.person == person, record.endedAt == nil,
                  record.program == progress.program || (record.program == nil && selection == BeginnerV1.program)
            else { return false }
            if fallback {
                do { try record.restoreStandardBalance(selection) } catch { return false }
            }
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
        if fallback { store() }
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

        let before = timer.preciseTime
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
        if timer.modern, let line = VoiceScript.latest(timer, after: changed ? -1 : before, from: quietUntil) {
            say(line)
        } else if !timer.modern && first <= timer.elapsed {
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
            // Includes the first repetition, or the voice would start counting from two.
            if restartsCount, timer.modern { VoiceScript.restart(timer).map(say) }
            else if restartsCount { announce(second: timer.elapsed) }
            return
        }
        if resumeCount != before, let word = [3: "三", 2: "二", 1: "一"][resumeCount] {
            // 三 is also a repetition. Name the recording made for the count-in.
            say(.init(text: word, id: "count.\(4 - resumeCount)"))
        }
    }

    // MARK: Controls

    /// Stops the spoken advice of the unwell page. Nothing else changes.
    func quiet() { hush() }

    func pause(_ reason: PauseReason = .tapped) {
        // Already paused there, but the advice may still be speaking. It does not start again on return.
        if stage == .confirmingUnwell, outcome == nil { return hush() }
        guard outcome == nil, stage == .training || stage == .resuming, timer.state != .finished else { return }
        hush()
        let wasTraining = stage == .training
        timer.pause()
        stage = .paused
        pauseReason = reason
        if wasTraining { pausedAt = .now }
        switch reason {
        case .tapped: say(CoachScript.pause)
        case .audioLost: say(CoachScript.audioLost)
        case .left: break
        }
        store()
    }

    func resume() {
        guard person.mayTrain, stage == .paused || stage == .confirmingEnd, !expireIfNeeded() else { return }
        if finishOnResume {
            clearUndo()
            return end(.completed)
        }
        clearUndo()
        // Paused time is outside the plan, so going back also gives back the time already counted.
        let back = timer.restartRepetition()
        activeTime = activeTime.map { max(.zero, $0 - back) }
        restartsCount = timer.restUntil == nil && (timer.elapsed == 0 || timer.pace?.rep != nil)
        resumeLeft = .seconds(timer.resumeSeconds)
        lastTick = .now
        stage = .resuming
        say(CoachScript.resume)
    }

    var canRestEarly: Bool {
        timer.restUntil == nil && timer.pace != nil && timer.pace?.side != .switching
    }

    func restEarly() {
        guard stage == .training || stage == .paused, canRestEarly else { return }
        timer.restEarly()
        guard let end = timer.restUntil else { return }
        session?.restedEarly = true
        quietUntil = end
        say(CoachScript.restEarly)
        store()
    }

    var canSkipPaused: Bool {
        timer.canSkip || timer.change == .watch || timer.change == .ready
    }

    func skip() {
        let paused = stage == .paused
        guard paused || stage == .training, (paused ? canSkipPaused : timer.canSkip), let current = timer.current else { return }
        hush()
        if paused { timer.resume() }
        defer { if paused { timer.pause() } }
        var point = timer.snapshot
        point.restUntil = nil
        if let step = timer.smallMoveIndex {
            let end = current.seconds - (step + 1) * SmallMove.seconds
            point.remaining = .seconds(end + SmallMove.seconds)
            // Keep the last stretch reversible until the user explicitly continues.
            if paused && end == 0 && timer.index == timer.intervals.count - 1 {
                finishOnResume = true
            } else {
                timer.advance(by: timer.remaining - .seconds(end))
            }
        } else {
            if timer.change != nil {
                timer.advance(by:timer.remaining)
            } else { point.remaining = .seconds(current.seconds) }
            timer.skip()
        }
        quietUntil = 0
        if timer.state == .finished { return end(.completed) }
        undoPoint = point
        undoLeft = .seconds(15)
        canUndo = true
        if paused {
            timer.pause()
            say(timer.modern ? .init(text: CoachScript.skipped) : CoachScript.skippedWhilePaused(timer.placeName))
            return store()
        }
        if timer.modern {
            say(.init(text:CoachScript.skipped))
            return store()
        }
        if let phase = timer.current?.phase,
           let line = CoachScript.line(for: phase, second: timer.elapsed, next: timer.upcoming,
                                       addressPrefix: person.addressPrefix, afterSkip: true, putDown: timer.previousWasWeighted, moves: timer.current?.moves) {
            say(.init(text: CoachScript.skipped + line.text))
        }
        store()
    }

    func undoSkip() {
        guard stage == .training || stage == .paused, canUndo, let undoPoint,
              timer.restore(undoPoint, as: stage == .paused ? .paused : .running),
              let phase = timer.current?.phase else { return }
        clearUndo()
        if stage == .paused {
            quietUntil = 0
            say(CoachScript.undone)
            return store()
        }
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

    func askToEnd() {
        guard stage == .paused else { return }
        stage = .confirmingEnd
        guard canSkipPaused else { return hush() }
        say(.init(text: VoiceScript.lines["pause.which"]!))
    }

    func stopChoice(skip: Bool) {
        guard stage == .confirmingEnd else { return }
        stage = .paused
        if skip { self.skip() } else { hush() }
    }

    func endEarly() {
        guard outcome == nil else { return }
        say(CoachScript.stopEarly)
        end(.stopped)
    }

    /// First tap: the advice and 120 are already on screen, nothing is recorded yet.
    func askIfUnwell() {
        guard outcome == nil, stage == .paused || stage == .confirmingEnd else { return }
        stage = .confirmingUnwell
        say(CoachScript.discomfort)
    }

    /// A wrong tap goes back to the pause screen, never straight into moving.
    func notUnwell() {
        guard stage == .confirmingUnwell else { return }
        hush()
        stage = .paused
        say(CoachScript.backFromUnwell)
    }

    func reportDiscomfort() {
        guard outcome == nil, stage == .confirmingUnwell else { return }
        end(.discomfort)
    }

    /// More than 30 minutes away: the body has cooled down, so do not continue.
    @discardableResult
    func expireIfNeeded(now: Date = .now) -> Bool {
        guard outcome == nil, stage == .paused || stage == .confirmingEnd || stage == .confirmingUnwell,
              now.timeIntervalSince(pausedAt) > WorkoutProgress.limit else { return false }
        // They said they felt unwell and never took it back.
        end(stage == .confirmingUnwell ? .discomfort : .expired)
        return true
    }

    func toggleImages() {
        person.showExerciseImages.toggle()
        try? context.save()
    }

    // MARK: Records

    private func clearUndo() {
        finishOnResume = false
        undoPoint = nil
        canUndo = false
    }

    @discardableResult
    private func announce(second: Int) -> Bool {
        if timer.modern {
            guard let line = VoiceScript.line(timer, second) else { return false }
            say(line)
            return true
        }
        guard let phase = timer.current?.phase,
              let line = CoachScript.line(for: phase, second: second, next: timer.upcoming, addressPrefix: person.addressPrefix, duration: timer.current?.seconds,
                                          putDown: timer.previousWasWeighted, moves: timer.current?.moves)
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
        WorkoutProgress(timer: timer.snapshot, sessionID: session?.sessionID, startedAt: startedAt,
                        savedAt: stage == .training ? .now : pausedAt,
                        activeTime: activeTime, startTimeZoneID: startTimeZoneID,
                        program: program, profileID: person.profileID).save(to: defaults)
    }

    private func end(_ reason: WorkoutSession.EndReason) {
        // Before saving and before the next page: the advice says to press a button that is only on this one.
        if stage == .confirmingUnwell { hush() }
        if reason == .completed { say(suggestedCompletion == .stopped ? CoachScript.finishShort : CoachScript.finish) }
        guard let session else {
            if reason == .discomfort {
                person.stoppedBeforeTrainingAt = .now
                pendingOutcome = .discomfort
                return retrySave()
            }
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

    func leaveUnsaved() {
        guard saveFailed else { return }
        context.rollback()
        outcome = .unsaved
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

    /// Timer estimate for the closing cue only. Never saved as feedback.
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
