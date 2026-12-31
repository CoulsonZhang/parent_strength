import SwiftData
import SwiftUI
import XCTest
@testable import ParentStrength

/// The spoken advice of page 32 stops with the page, and the internal shortcuts do what they say. Nothing is played or dialled.
@MainActor
final class Round85Tests: XCTestCase {
    private enum Event: Equatable { case say(String), hush, saved }
    private var events = [Event]()
    private var store: ModelContainer!
    private var defaults: UserDefaults!
    private var person: Person!

    override func setUp() async throws {
        store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                   configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        defaults = try XCTUnwrap(UserDefaults(suiteName: "Round85Tests"))
        defaults.removePersistentDomain(forName: "Round85Tests")
        person = Person()
        store.mainContext.insert(person)
        try store.mainContext.save()
        events = []
    }

    private func workout(after seconds: Int) throws -> WorkoutController {
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { [unowned self] in events.append(.say($0.text)) }, hush: { [unowned self] in events.append(.hush) })
        try workout.prepare(symptomsResolved: true)
        workout.start()
        for _ in 0..<seconds { workout.advance(by: .seconds(1)) }
        return workout
    }
    private func unwell(after seconds: Int, stopping: Bool = false) throws -> WorkoutController {
        let one = try workout(after: seconds)
        one.pause()
        if stopping { one.askToEnd() }
        one.askIfUnwell()
        XCTAssertEqual(events.last, .say(CoachScript.discomfort.text))
        events = []
        return one
    }

    // MARK: Page 32

    func testStoppingFromTheUnwellPageIsSilentBeforeItIsSaved() throws {
        for (seconds, stopping) in [(5, false), (5, true), (400, false), (400, true)] {
            let one = try unwell(after: seconds, stopping: stopping)
            let saves = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: nil, queue: nil) { [unowned self] _ in
                MainActor.assumeIsolated { events.append(.saved) }
            }
            defer { NotificationCenter.default.removeObserver(saves) }
            one.reportDiscomfort()
            XCTAssertEqual(events.first, .hush)
            XCTAssertFalse(events.contains { if case .say = $0 { true } else { false } })
            guard case .discomfort = one.outcome else { return XCTFail("no outcome") }
            let after = events
            one.reportDiscomfort()
            XCTAssertEqual(events, after, "ended twice")
        }
    }

    func testAWrongTapStopsTheAdviceAndSaysWhereTheyAre() throws {
        let one = try unwell(after: 400)
        one.notUnwell()
        XCTAssertEqual(events, [.hush, .say(CoachScript.backFromUnwell.text)])
        XCTAssertEqual(one.stage, .paused)
        XCTAssertNil(one.outcome)
    }

    /// Leaving the app, a call or a lost speaker. The page stays, nothing is recorded and nothing is said again.
    func testLeavingTheAppStopsTheAdvice() throws {
        for reason in [WorkoutController.PauseReason.left, .audioLost] {
            let one = try unwell(after: 400)
            one.pause(reason)
            XCTAssertEqual(events, [.hush])
            XCTAssertEqual(one.stage, .confirmingUnwell)
            XCTAssertNil(one.outcome)
        }
    }

    func testExpiryOnTheUnwellPageIsSilent() throws {
        let one = try unwell(after: 400)
        XCTAssertTrue(one.expireIfNeeded(now: .now.addingTimeInterval(WorkoutProgress.limit + 60)))
        XCTAssertEqual(events.first, .hush)
        XCTAssertFalse(events.contains { if case .say = $0 { true } else { false } })
        guard case .discomfort = one.outcome else { return XCTFail("no outcome") }
    }

    // MARK: Internal shortcuts

    /// Every press lands on the first moment of a different movement, and the presses reach the end.
    func testNextMoveWalksTheWholePlan() throws {
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] { for alternate in [false, true] {
            var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage).intervals)
            timer.start()
            timer.advance(by: .milliseconds(1300))
            var presses = 0
            while timer.state == .running, presses < 100 {
                let place = [timer.index, timer.smallMoveIndex ?? -1]
                timer.advance(by: timer.untilNextMove)
                presses += 1
                guard timer.state == .running else { break }
                XCTAssertNotEqual([timer.index, timer.smallMoveIndex ?? -1], place)
                if case .work = timer.current?.phase { XCTAssertEqual(timer.elapsed, 0) } else {
                    XCTAssertNotNil(timer.smallMoveIndex)
                    XCTAssertEqual(timer.elapsed % SmallMove.seconds, 0)
                }
            }
            XCTAssertEqual(timer.state, .finished)
            XCTAssertEqual(presses, timer.intervals.reduce(1) { total, one in
                if case .work = one.phase { return total + 1 }
                return total + (one.moves ?? SmallMove.moves(in: one.phase) ?? []).count
            })
        } }
    }

    func testEndingAPartStopsAtTheRest() throws {
        let one = try workout(after: 0)
        one.fastForward(\.untilNextMove)
        while one.timer.smallMoveIndex != nil { one.fastForward(\.untilNextMove) }
        guard case .work = one.timer.current?.phase else { return XCTFail("not at a set") }
        let index = one.timer.index
        one.fastForward { _ in .seconds(10) }
        XCTAssertEqual(one.timer.elapsed, 10)
        one.fastForward(\.untilNextPart)
        XCTAssertEqual(one.timer.index, index + 1)
        XCTAssertEqual(one.timer.elapsed, 0)
        guard case .transition = one.timer.current?.phase else { return XCTFail("not between movements") }
    }

    func testFastForwardContinuesAPausedWorkoutAndEndsItNormally() throws {
        let one = try workout(after: 400)
        one.pause()
        one.fastForward { _ in .seconds(10) }
        XCTAssertEqual(one.stage, .training)
        one.fastForward(\.untilEnd)
        guard case .checkIn = one.outcome else { return XCTFail("no questions") }
        let session = try XCTUnwrap(one.session)
        XCTAssertEqual(session.endReason, .completed)
        XCTAssertFalse(session.mostlySkipped)
        XCTAssertNil(WorkoutProgress.load(from: defaults))
    }

    /// From the first second, over everything at once.
    func testStraightToTheEndHasARecord() throws {
        let one = try workout(after: 0)
        one.fastForward(\.untilEnd)
        guard case .checkIn = one.outcome else { return XCTFail("no questions") }
        XCTAssertEqual(one.session?.endReason, .completed)
        XCTAssertEqual(try store.mainContext.fetchCount(FetchDescriptor<WorkoutSession>()), 1)
    }

    func testNoShortcutLeavesTheUnwellPage() throws {
        let one = try unwell(after: 400)
        one.fastForward(\.untilEnd)
        XCTAssertEqual(one.stage, .confirmingUnwell)
        XCTAssertNil(one.outcome)
        XCTAssertEqual(events, [])
    }

    func testResetRemovesOnlyTodaysRecords() throws {
        let context = store.mainContext, now = Date(), other = Person()
        context.insert(other)
        let day = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: -1, to: now))
        for (owner, date) in [(person!, now), (person!, day), (other, now)] {
            let session = WorkoutSession(person: owner, startedAt: date)
            context.insert(session)
            session.recordFeedback(.moderate, [.none], completion: .full)
        }
        person.stoppedBeforeTrainingAt = now
        try context.save()
        _ = try workout(after: 5)
        XCTAssertNotNil(WorkoutProgress.load(from: defaults))
        try person.resetToday(in: context, defaults: defaults, now: now)
        let left = try context.fetch(FetchDescriptor<WorkoutSession>())
        XCTAssertEqual(Set(left.map(\.startedAt)), [day, now])
        XCTAssertEqual(left.first { $0.startedAt == now }?.person, other)
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<CheckIn>()), 2)
        XCTAssertNil(person.stoppedBeforeTrainingAt)
        XCTAssertNil(WorkoutProgress.load(from: defaults))
    }

    func testTheButtonStaysOnTheScreen() {
        for space in [CGSize(width: 393, height: 759), CGSize(width: 375, height: 647)] {
            for x in [-9999.0, 9999] { for y in [-9999.0, 9999] {
                let at = ShortcutLayer.settled(.zero, CGSize(width: x, height: y), in: space)
                XCTAssertTrue((ShortcutLayer.size + 12 - space.width ... 0).contains(at.width))
                let top = space.height * 0.22 + at.height
                XCTAssertGreaterThanOrEqual(top, -0.01)
                XCTAssertLessThanOrEqual(top + 2 * ShortcutLayer.size + 10, space.height + 0.01)
            } }
        }
    }
}
