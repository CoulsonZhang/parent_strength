import SwiftData
import XCTest
@testable import ParentStrength

@MainActor
final class ParentsUITests: XCTestCase {
    private var store: ModelContainer!
    private var defaults: UserDefaults!
    private var person: Person!
    private var spoken: [String] = []

    override func setUp() async throws {
        store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        defaults = UserDefaults(suiteName: "ParentsUITests")
        defaults.removePersistentDomain(forName: "ParentsUITests")
        spoken = []
        person = Person()
        store.mainContext.insert(person)
    }

    private func controller(at seconds: Int = 0) -> WorkoutController {
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { [weak self] in self?.spoken.append($0.text) }, hush: {})
        workout.person.screening = .under69
        workout.start()
        // Small steps, like the real clock.
        for _ in 0..<(seconds * 5) { workout.advance(by: .milliseconds(200)) }
        return workout
    }

    private var sessions: [WorkoutSession] {
        (try? store.mainContext.fetch(FetchDescriptor<WorkoutSession>())) ?? []
    }

    func testAgeReminderAllowsStartAndResumeWithoutDoctorConfirmation() throws {
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        XCTAssertThrowsError(try workout.prepare())
        workout.person.screening = .needsDoctor
        try store.mainContext.save()
        try workout.prepare()
        workout.start()
        XCTAssertEqual(workout.timer.state, .running)
        workout.pause()
        workout.resume()
        XCTAssertEqual(workout.stage, .resuming)
        XCTAssertEqual(try ModelContext(store).fetch(FetchDescriptor<Person>()).map(\.screening), [.needsDoctor])
    }

    func testPreviouslyConfirmedProfileCanStillTrain() throws {
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        workout.person.screening = .doctorConfirmed
        workout.start()
        XCTAssertEqual(workout.timer.state, .running)
    }

    func testRestAndRestoreAtRowSwitch() throws {
        let workout = controller(at: 340)
        XCTAssertEqual(workout.timer.visibleCountdown, 25)
        workout.restEarly()
        workout.pause()
        let resumed = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { [weak self] in self?.spoken.append($0.text) }, hush: {})
        XCTAssertTrue(resumed.restore(try XCTUnwrap(WorkoutProgress.load(from: defaults))))
        resumed.resume()
        resumed.advance(by: .seconds(5))
        let before = spoken.count
        resumed.advance(by: .seconds(24))
        XCTAssertEqual(spoken.count, before)
        resumed.advance(by: .seconds(1))
        XCTAssertEqual(PlayerScene(resumed.timer).side, "换左边")
        XCTAssertEqual(resumed.timer.visibleCountdown, 5)
        resumed.pause()
        resumed.resume()
        resumed.advance(by: .seconds(5))
        resumed.advance(by: .seconds(5))
        XCTAssertEqual(spoken.last, "1，拉")
        XCTAssertEqual(resumed.timer.visibleCountdown, 30)
        XCTAssertEqual(PlayerScene(resumed.timer).side, "左边")
        XCTAssertNil(resumed.timer.restUntil)
        resumed.advance(by: .seconds(1080))
        XCTAssertEqual(resumed.suggestedCompletion, .partial)
        XCTAssertTrue(resumed.session?.restedEarly == true)
    }

    func testCustomAddressAndActiveDuration() throws {
        person.addressForm = "  Alex "
        let workout = controller(at: 240)
        XCTAssertTrue(spoken.first?.hasPrefix("Alex\u{ff0c}") == true)
        workout.pause()
        workout.advance(by: .seconds(20))
        let resumed = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        XCTAssertTrue(resumed.restore(try XCTUnwrap(WorkoutProgress.load(from: defaults))))
        resumed.resume()
        resumed.advance(by: .seconds(5))
        resumed.skip()
        resumed.advance(by: .seconds(10))
        resumed.endEarly()
        XCTAssertEqual(resumed.session?.activeSeconds, 250)
    }

    func testScriptFollowsDesignTimeline() {
        let workout = controller(at: 1080)
        XCTAssertEqual(spoken.first?.hasPrefix("\u{54b1}\u{4eec}\u{5f00}\u{59cb}\u{4e86}\u{3002}"), true)
        XCTAssertEqual(spoken.last, CoachScript.finish.text)
        XCTAssertEqual(spoken.filter { $0 == "1，起" }.count, 2)
        XCTAssertEqual(spoken.filter { $0 == "5，拉" }.count, 4)
        XCTAssertEqual(spoken.filter { $0 == "放稳哑铃，再换左边。" }.count, 4)
        XCTAssertEqual(spoken.filter { $0 == "三、二、一。" }.count, 12)
        XCTAssertTrue(spoken.contains("慢慢收好。下一个，推墙俯卧撑。面对墙，双手扶墙。"))
        XCTAssertTrue(spoken.contains("\u{70ed}\u{8eab}\u{505a}\u{5b8c}\u{4e86}\u{3002}\u{7b2c}\u{4e00}\u{4e2a}\u{52a8}\u{4f5c}\u{ff0c}\u{6905}\u{5b50}\u{8d77}\u{7acb}\u{3002}\u{5750}\u{5230}\u{6905}\u{5b50}\u{524d}\u{534a}\u{8fb9}\u{ff0c}\u{811a}\u{8e29}\u{7a33}\u{3002}"))
        guard case .checkIn = workout.outcome else { return XCTFail("no check-in") }
        XCTAssertEqual(workout.session?.activeSeconds, 1080)
        XCTAssertEqual(workout.session?.endReason, .completed)
        XCTAssertEqual(workout.suggestedCompletion, .full)
        XCTAssertNil(WorkoutProgress.load(from: defaults))
    }

    func testEveryMomentHasAUsableScene() {
        var timer = WorkoutTimer()
        timer.start()
        while timer.state != .finished {
            let scene = PlayerScene(timer)
            XCTAssertTrue((1...60).contains(timer.visibleCountdown))
            if !scene.isPreparation {
                XCTAssertFalse(scene.name.isEmpty)
                XCTAssertLessThanOrEqual(scene.name.count, 5)
            }
            if let image = scene.image {
                XCTAssertNotNil(UIImage(named: image + "_start"))
                XCTAssertNotNil(UIImage(named: image + "_effort"))
            }
            timer.advance(by: .seconds(1))
        }
    }

    func testOnlyRoundOneCounts() {
        let early = controller(at: 200)
        early.pause()
        early.askToEnd()
        early.endEarly()
        guard case .nothingRecorded = early.outcome else { return XCTFail("recorded too early") }
        XCTAssertTrue(sessions.isEmpty)

        let counted = controller(at: 226)
        counted.pause()
        counted.reportDiscomfort()
        guard case .discomfort = counted.outcome else { return XCTFail("wrong outcome") }
        XCTAssertEqual(sessions.first?.endReason, .discomfort)
        XCTAssertNil(sessions.first?.checkIn)
    }

    func testSkipCanBeUndoneFromTheStart() {
        let workout = controller(at: 240)
        workout.skip()
        XCTAssertTrue(workout.canUndo)
        XCTAssertEqual(workout.session?.skippedExercises.count, 1)
        XCTAssertFalse(workout.timer.canSkip)
        workout.undoSkip()
        XCTAssertEqual(workout.timer.visibleCountdown, 35)
        XCTAssertEqual(workout.timer.placeName, "\u{6905}\u{5b50}\u{8d77}\u{7acb}")
        XCTAssertEqual(workout.session?.skippedExercises.count, 0)
        workout.skip()
        workout.advance(by: .seconds(15))
        XCTAssertFalse(workout.canUndo)
    }

    func testSmallMoveSkipStaysInsideWarmup() {
        let workout = controller(at: 70)
        workout.skip()
        XCTAssertEqual(workout.timer.current?.phase, .warmup)
        XCTAssertEqual(workout.timer.placeName, "\u{8f6c}\u{8f6c}\u{80a9}\u{8180}")
        XCTAssertEqual(workout.timer.visibleCountdown, 30)
        workout.undoSkip()
        XCTAssertEqual(workout.timer.placeName, "\u{539f}\u{5730}\u{8e0f}\u{6b65}")
        XCTAssertEqual(workout.timer.visibleCountdown, 30)
        XCTAssertEqual(workout.timer.skippedCount, 0)
    }

    func testPauseCountsInBeforeContinuing() {
        let workout = controller(at: 240)
        let left = workout.timer.remaining
        workout.pause()
        workout.advance(by: .seconds(60))
        workout.resume()
        workout.advance(by: .seconds(4))
        XCTAssertEqual(workout.timer.remaining, left)
        XCTAssertEqual(workout.stage, .resuming)
        workout.advance(by: .seconds(1))
        XCTAssertEqual(workout.stage, .training)
    }

    func testRelaunchContinuesSameSessionAndExpires() throws {
        let first = controller(at: 240)
        first.pause(.left)
        let progress = try XCTUnwrap(WorkoutProgress.load(from: defaults))
        let second = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                       say: { _ in }, hush: {})
        XCTAssertTrue(second.restore(progress))
        XCTAssertEqual(second.timer.placeName, "\u{6905}\u{5b50}\u{8d77}\u{7acb}")
        XCTAssertFalse(second.expireIfNeeded(now: progress.savedAt.addingTimeInterval(1799)))
        XCTAssertTrue(second.expireIfNeeded(now: progress.savedAt.addingTimeInterval(1801)))
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions.first?.endReason, .expired)
        XCTAssertEqual(sessions.first?.endedAt, progress.savedAt)
    }

    func testCountsUseDaysAndMondayWeeks() throws {
        var calendar = TrainingLog.mondayCalendar
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        func date(_ day: Int, _ hour: Int = 9) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
        }
        let someone = Person()
        // Sunday 27th, then Monday 28th twice.
        let log = TrainingLog([date(27), date(28), date(28, 18)].map { WorkoutSession(person: someone, startedAt: $0) },
                              calendar: calendar)
        XCTAssertEqual(log.count(in: .weekOfYear, of: date(29)), 1)
        XCTAssertEqual(log.count(in: .month, of: date(29)), 2)
        XCTAssertEqual(HomeView.status(log, now: date(29)), "\u{8fd9}\u{5468}\u{7ec3}\u{4e86} 1 \u{6b21}")
        XCTAssertEqual(HomeView.status(TrainingLog([]), now: date(29)), "今天练第一次，慢慢来")
        // 1 December 2026 is a Tuesday.
        let weeks = CalendarView.weeks(of: date(1), calendar: calendar)
        XCTAssertEqual(weeks.count, 5)
        XCTAssertNil(weeks[0][0])
        XCTAssertEqual(weeks[0][1], calendar.startOfDay(for: date(1)))
        XCTAssertEqual(weeks.joined().compactMap { $0 }.count, 31)
    }

    func testMostlySkippedWorkoutIsThankedNotCalledFinished() {
        let skipped = controller(at: 226)
        while skipped.outcome == nil {
            if skipped.timer.canSkip { skipped.skip() } else { skipped.advance(by: .seconds(1)) }
        }
        XCTAssertEqual(skipped.session?.endReason, .completed)
        XCTAssertEqual(skipped.suggestedCompletion, .stopped)
        XCTAssertEqual(skipped.session?.mostlySkipped, true)
        XCTAssertEqual(CompletionView.title(skipped.session!), "今天辛苦了！")
        XCTAssertEqual(spoken.last, CoachScript.finishShort.text)
        // Their own "全部做完" does not override what was recorded.
        skipped.session?.checkIn = CheckIn(difficulty: .easy, discomforts: [], completion: .full)
        XCTAssertEqual(CompletionView.title(skipped.session!), "今天辛苦了！")

        person.addressForm = "王老师"
        let whole = controller(at: 1080)
        XCTAssertEqual(CompletionView.title(whole.session!), "王老师，今天练完了！")
        whole.session?.checkIn = CheckIn(difficulty: .easy, discomforts: [], completion: .stopped)
        XCTAssertEqual(CompletionView.title(whole.session!), "王老师，今天辛苦了！")
    }

    func testAgeIsAskedOnceAYear() throws {
        let calendar = FamilyFixture.calendar, asked = FamilyFixture.date(2026, 12, 29)
        XCTAssertTrue(person.needsAgeCheck(now: asked))
        person.screening = .under69
        XCTAssertTrue(person.needsAgeCheck(now: asked), "an undated answer is asked once more")
        person.screenedAt = asked
        XCTAssertFalse(person.needsAgeCheck(now: asked, calendar: calendar))
        XCTAssertFalse(person.needsAgeCheck(now: FamilyFixture.date(2027, 12, 28), calendar: calendar))
        XCTAssertTrue(person.needsAgeCheck(now: FamilyFixture.date(2027, 12, 29), calendar: calendar))
        XCTAssertTrue(person.needsAgeCheck(now: FamilyFixture.date(2026, 12, 1), calendar: calendar), "clock moved back")
    }

    func testNothingCanMakeSoundUnderTest() { XCTAssertTrue(WorkoutSpeech.muted) }

    func testNoneExcludesSymptoms() {
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.none]), [.knee])
        XCTAssertEqual(CheckInView.toggled(.none, in: [.knee, .other]), [.none])
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.knee]), [])
    }
}
