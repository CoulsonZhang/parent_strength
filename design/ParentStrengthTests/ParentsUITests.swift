import SwiftData
import UIKit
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

    func testUnconfirmedTrialRestoresOnStandardProgram() throws {
        let base = try WorkoutPlan.practice(.weekThree,alternate:false).compose(stage:.weekThree)
        let trial = base.replacingBalance(.toeTaps)
        var timer = WorkoutTimer(intervals:trial.intervals)
        timer.start()
        timer.advance(by:.seconds(100))
        let progress = WorkoutProgress(timer:timer.snapshot,startedAt:.now,savedAt:.now,program:trial,profileID:person.profileID)
        let workout = WorkoutController(person:person,context:store.mainContext,defaults:defaults,say:{ _ in },hush:{})
        XCTAssertTrue(workout.restore(progress))
        XCTAssertEqual(workout.program,base)
        XCTAssertEqual(workout.timer.countdown,timer.countdown)
        XCTAssertEqual(workout.stage,.paused)
    }

    func testStopChoiceDuringPreviewAndLastStretchIsReversible() {
        let workout = controller(at:291)
        XCTAssertEqual(workout.timer.change,.watch)
        workout.pause()
        workout.askToEnd()
        workout.stopChoice(skip:true)
        XCTAssertEqual(workout.stage,.paused)
        XCTAssertEqual(workout.timer.skippedExercises.last?.exerciseID,"wallPush")
        workout.undoSkip()
        XCTAssertEqual(workout.timer.change,.watch)
        workout.resume()
        workout.advance(by:.seconds(10))
        workout.advance(by:.seconds(770))
        XCTAssertEqual(workout.timer.smallMoveIndex,3)
        workout.pause()
        workout.askToEnd()
        workout.stopChoice(skip:true)
        XCTAssertNil(workout.outcome)
        XCTAssertTrue(workout.canUndo)
        workout.undoSkip()
        XCTAssertEqual(workout.timer.visibleCountdown,30)
        workout.askToEnd()
        workout.stopChoice(skip:true)
        workout.resume()
        guard case .checkIn = workout.outcome else { return XCTFail("final skip did not finish") }
    }

    func testUnconfirmedTrialInterruptedDuringSecondBalance() throws {
        for version in [4,5] {
            let base = try WorkoutPlan.practice(.weekThree,alternate:false,version:version).compose(stage:.weekThree)
            let trial = base.replacingBalance(.toeTaps)
            let index = try XCTUnwrap(trial.balanceIndex)
            var timer = WorkoutTimer(intervals:trial.intervals)
            timer.start()
            timer.advance(by:.seconds(trial.intervals.prefix(index).reduce(3){$0+$1.seconds}))
            let progress = WorkoutProgress(timer:timer.snapshot,startedAt:.now,savedAt:.now,program:trial,profileID:person.profileID)
            let workout = WorkoutController(person:person,context:store.mainContext,defaults:defaults,say:{ _ in },hush:{})
            XCTAssertTrue(workout.restore(progress))
            XCTAssertEqual(workout.program,base)
            XCTAssertEqual(workout.timer.index,index+1)
            XCTAssertEqual(workout.stage,.paused)
        }
    }

    func testMVPStartAndResumeWithoutAge() throws {
        XCTAssertFalse(MVP.healthScreening)
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        try workout.prepare()
        workout.start()
        XCTAssertEqual(workout.timer.state, .running)
        workout.pause()
        workout.resume()
        XCTAssertEqual(workout.stage, .resuming)
        XCTAssertNil(person.screening)
    }

    func testWindowPoseAndMountain() throws {
        var timer = WorkoutTimer(intervals: try person.nextProgram().intervals)
        timer.start()
        timer.advance(by: .seconds(189))
        XCTAssertEqual(timer.mountain, 0)
        timer.advance(by: .seconds(57))
        XCTAssertEqual(timer.pose(reduced: false), "stand_4")
        XCTAssertEqual(timer.pose(reduced: true), "stand_8")
        timer.advance(by: .seconds(1))
        XCTAssertEqual(timer.pose(reduced: false), "stand_8")
        timer.advance(by: .seconds(4))
        XCTAssertEqual(timer.pose(reduced: false), "stand_0")
        let height = timer.mountain
        XCTAssertGreaterThan(height, 0.25)
        timer.skip()
        XCTAssertEqual(timer.mountain, height)
        let snapshot = timer.snapshot
        timer.advance(by: .seconds(21))
        XCTAssertGreaterThan(timer.mountain, height)
        XCTAssertTrue(timer.restore(snapshot, as: .running))
        XCTAssertEqual(timer.mountain, height)
        timer.advance(by: .seconds(20))
        timer.restEarly()
        timer.advance(by: .seconds(35))
        XCTAssertEqual(timer.mountain, height, accuracy: 0.00001)
    }

    func testAllWindowFramesLoadAndMountainReachesSummit() throws {
        var timer = WorkoutTimer(intervals: try person.nextProgram().intervals)
        timer.start()
        var names: Set<String> = []
        while timer.state == .running {
            if let pose = timer.pose(reduced: false) { names.insert("min_" + pose) }
            timer.advance(by: .milliseconds(100))
        }
        XCTAssertEqual(timer.mountain, 1, accuracy: 0.00001)
        XCTAssertEqual(names.count, 166) // Round 34 added fetch and putdown
        for name in names.union(["room", "view", "today"]) {
            XCTAssertNotNil(UIImage(named: "window_" + name), name)
        }
    }

    func testSeasonSealRequiresConfirmedComfortableFinish() {
        let session = WorkoutSession(person: person)
        session.endReason = .completed
        XCTAssertFalse(CompletionView.earnedSeal(session))
        session.checkIn = CheckIn(difficulty: .moderate, discomforts: [.none], completion: .full)
        XCTAssertTrue(CompletionView.earnedSeal(session))
        session.endReason = .discomfort
        XCTAssertFalse(CompletionView.earnedSeal(session))
    }

    func testAgeReminderAllowsStartAndResumeWithoutDoctorConfirmation() throws {
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        // Round 21: the age answer no longer stands between anyone and training. Turning the switch on brings it back.
        XCTAssertEqual(workout.person.mayTrain, !MVP.healthScreening)
        if MVP.healthScreening { XCTAssertThrowsError(try workout.prepare()) }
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
        let workout = controller(at: 370)
        XCTAssertEqual(workout.timer.visibleCountdown, 25)
        workout.restEarly()
        workout.pause()
        let resumed = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { [weak self] in self?.spoken.append($0.text) }, hush: {})
        XCTAssertTrue(resumed.restore(try XCTUnwrap(WorkoutProgress.load(from: defaults))))
        resumed.resume()
        resumed.advance(by: .seconds(15))
        let before = spoken.count
        resumed.advance(by: .seconds(24))
        XCTAssertEqual(spoken.count, before)
        resumed.advance(by: .seconds(1))
        XCTAssertEqual(PlayerScene(resumed.timer).side, "换左边")
        XCTAssertEqual(resumed.timer.visibleCountdown, 5)
        resumed.pause()
        resumed.resume()
        resumed.advance(by: .seconds(15))
        resumed.advance(by: .seconds(5))
        XCTAssertEqual(spoken.last, "第一次")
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
        XCTAssertEqual(spoken.first,VoiceScript.lines["ready.1"])
        workout.pause()
        workout.advance(by: .seconds(20))
        let resumed = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { _ in }, hush: {})
        XCTAssertTrue(resumed.restore(try XCTUnwrap(WorkoutProgress.load(from: defaults))))
        resumed.resume()
        resumed.advance(by: .seconds(10))
        resumed.skip()
        resumed.advance(by: .seconds(10))
        resumed.endEarly()
        XCTAssertEqual(resumed.session?.activeSeconds, 250)
    }

    func testUnwellFromStopChoiceAndEarlyLastCount() {
        let workout = controller(at:261) // chair stands start at 245, fifth starts at 273
        workout.advance(by:.milliseconds(10799))
        XCTAssertFalse(spoken.contains("最后一次"))
        workout.advance(by:.milliseconds(1))
        XCTAssertEqual(spoken.last,"最后一次")
        workout.pause()
        workout.askToEnd()
        XCTAssertEqual(spoken.last,VoiceScript.lines["pause.which"])
        workout.askIfUnwell()
        XCTAssertEqual(workout.stage,.confirmingUnwell)
        XCTAssertEqual(spoken.last,VoiceScript.lines["stop.unwell"])
        workout.notUnwell()
        XCTAssertEqual(workout.stage,.paused)
    }

    func testScriptFollowsDesignTimeline() {
        let workout = controller(at: 1080)
        XCTAssertEqual(spoken.first, VoiceScript.lines["ready.1"])
        XCTAssertEqual(spoken.last, CoachScript.finish.text)
        XCTAssertEqual(spoken.filter { $0 == "第一次" }.count, 12)
        XCTAssertEqual(spoken.filter { $0 == "最后一次" }.count, 12)
        XCTAssertEqual(spoken.filter { $0 == VoiceScript.lines["row.switch"] }.count, 2)
        XCTAssertEqual(spoken.filter { $0 == "一" }.count, 12)
        XCTAssertEqual(spoken.filter { $0.hasSuffix("。先看，别跟。") }.count, 12)
        XCTAssertTrue(spoken.contains("下一个，推墙。先看，别跟。"))
        XCTAssertTrue(spoken.contains("下一个，前后脚站。先看，别跟。"))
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
        let early = controller(at: 189)
        early.pause()
        early.askToEnd()
        early.endEarly()
        guard case .nothingRecorded = early.outcome else { return XCTFail("recorded too early") }
        XCTAssertTrue(sessions.isEmpty)

        let counted = controller(at: 191)
        counted.pause()
        counted.askIfUnwell()
        counted.reportDiscomfort()
        guard case .discomfort = counted.outcome else { return XCTFail("wrong outcome") }
        XCTAssertEqual(sessions.first?.endReason, .discomfort)
        XCTAssertNil(sessions.first?.checkIn)
    }

    func testSkipCanBeUndoneFromTheStart() {
        let workout = controller(at: 260)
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
        let workout = controller(at: 30)
        workout.skip()
        XCTAssertEqual(workout.timer.current?.phase, .warmup)
        XCTAssertEqual(workout.timer.placeName, "手指上移")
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
        workout.advance(by: .seconds(9))
        XCTAssertEqual(workout.timer.remaining, left)
        XCTAssertEqual(workout.stage, .resuming)
        workout.advance(by: .seconds(1))
        XCTAssertEqual(workout.stage, .training)
    }

    func testRelaunchContinuesSameSessionAndExpires() throws {
        let first = controller(at: 200)
        first.pause(.left)
        let progress = try XCTUnwrap(WorkoutProgress.load(from: defaults))
        let second = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                       say: { _ in }, hush: {})
        XCTAssertTrue(second.restore(progress))
        XCTAssertEqual(second.timer.placeName, "前后脚站")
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
        XCTAssertEqual(CompletionView.title(whole.session!), "王老师，今天辛苦了！")
        whole.session?.recordFeedback(.easy, [.none], completion: .full)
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

    /// The number spoken and the number shown are the same at every second of every plan.
    func testTheScreenCountsWithTheVoice() throws {
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] {
            var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(stage, alternate: false).compose(stage: stage).intervals)
            timer.start()
            var counted = 0
            while timer.state == .running {
                let scene = PlayerScene(timer)
                if case let .work(_, exercise) = timer.current?.phase {
                    XCTAssertEqual(scene.rep == nil, exercise.dose?.reps == nil || timer.pace?.side == .switching)
                    if let cue = timer.pace?.cue, let spoken = cue.split(separator: "，").first.flatMap({ Int($0) }) {
                        XCTAssertEqual(scene.rep, spoken)
                        counted += 1
                    }
                } else { XCTAssertNil(scene.rep) }
                timer.advance(by: .seconds(1))
            }
            XCTAssertEqual(counted, 2 * 6 * (stage == .introduction ? 5 : 8))
        }
    }

    func testSkipOnThePauseScreenStaysPausedAndCanBeTakenBack() {
        let workout = controller(at: 260)
        workout.pause()
        workout.skip()
        XCTAssertEqual(workout.stage, .paused)
        XCTAssertEqual(workout.timer.state, .paused)
        XCTAssertEqual(workout.session?.skippedExercises.map(\.exerciseID), ["chairStand"])
        workout.advance(by: .seconds(60))
        XCTAssertTrue(workout.canUndo, "no 15 second rush")
        workout.undoSkip()
        XCTAssertEqual(workout.stage, .paused)
        XCTAssertEqual(workout.session?.skippedExercises.count, 0)
        workout.resume()
        workout.advance(by: .seconds(10))
        XCTAssertEqual(spoken.last, "第一次", "the voice starts from one, like the screen")
        XCTAssertEqual(PlayerScene(workout.timer).rep, 1)
        workout.pause()
        workout.skip()
        workout.resume()
        XCTAssertFalse(workout.canUndo)
    }

    func testWarmupSkipWhilePaused() {
        let workout = controller(at: 30)
        workout.pause()
        workout.skip()
        XCTAssertEqual(workout.stage, .paused)
        XCTAssertEqual(workout.timer.state, .paused)
        XCTAssertEqual(workout.timer.placeName, "手指上移")
    }

    func testUnwellCanBeTakenBackUntilConfirmed() throws {
        let workout = controller(at: 240)
        workout.pause()
        workout.askIfUnwell()
        XCTAssertEqual(workout.stage, .confirmingUnwell)
        XCTAssertEqual(spoken.last, CoachScript.discomfort.text)
        XCTAssertNil(workout.session?.endReason)
        workout.notUnwell()
        XCTAssertEqual(workout.stage, .paused)
        XCTAssertNil(workout.outcome)
        XCTAssertEqual(person.lastTime, .fine)
        workout.askIfUnwell()
        workout.reportDiscomfort()
        guard case .discomfort = workout.outcome else { return XCTFail("not stopped") }
        XCTAssertEqual(person.lastTime, .previousStop)
    }

    func testAnUnansweredUnwellIsKeptAsUnwell() {
        let workout = controller(at: 240)
        workout.pause()
        workout.askIfUnwell()
        XCTAssertTrue(workout.expireIfNeeded(now: .now.addingTimeInterval(1801)))
        XCTAssertEqual(workout.session?.endReason, .discomfort)
    }

    func testOnlyRedFlagsLeadToTheDoctorPage() throws {
        let workout = controller(at: 1080)
        let session = try XCTUnwrap(workout.session)
        func after(_ symptoms: Set<CheckIn.Discomfort>) -> Person.LastTime {
            session.checkIn = CheckIn(difficulty: .moderate, discomforts: symptoms, completion: .full)
            return person.lastTime
        }
        XCTAssertEqual(after([.none]), .fine)
        XCTAssertEqual(after([.knee]), .sore("膝盖"))
        XCTAssertEqual(after([.shoulder, .knee, .lowerBack]), .sore("膝盖、腰、肩膀"))
        XCTAssertEqual(after([.other]), .sore("有地方"))
        XCTAssertEqual(after([.dizziness]), .review)
        XCTAssertEqual(after([.knee, .chest]), .review)
        // Nothing starts until they have answered, and then it does.
        _ = after([.knee])
        XCTAssertThrowsError(try person.nextProgram())
        XCTAssertNoThrow(try person.nextProgram(symptomsResolved: true))
    }

    func testSolarTermsFollowTheBeijingDate() {
        func term(_ month: Int, _ day: Int, _ year: Int = 2027) -> String {
            SolarTerm.line(SolarTerm.beijing.date(from: DateComponents(year: year, month: month, day: day, hour: 9))!)
        }
        XCTAssertEqual(term(12, 29, 2026), "冬至时节")
        XCTAssertEqual(term(1, 4), "冬至时节")
        XCTAssertEqual(term(1, 5), "今天小寒")
        XCTAssertEqual(term(1, 20), "今天大寒")
        XCTAssertEqual(term(3, 21), "今天春分")
        XCTAssertEqual(term(8, 8), "今天立秋")
        XCTAssertEqual(term(12, 21), "大雪时节")
        for index in 0..<24 { XCTAssertNotNil(UIImage(named: String(format: "term_%02d", index))) }
    }

    func testNothingCanMakeSoundUnderTest() { XCTAssertTrue(WorkoutSpeech.muted) }

    func testNoneExcludesSymptoms() {
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.none]), [.knee])
        XCTAssertEqual(CheckInView.toggled(.none, in: [.knee, .other]), [.none])
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.knee]), [])
    }
}

extension ParentsUITests {
    func testPendingFeedbackPersistsWithoutCompletion() throws {
        let workout = controller(at: 1080)
        let session = try XCTUnwrap(workout.session)
        session.recordFeedback(.moderate, [.knee], completion: nil)
        try store.mainContext.save()
        let fresh = ModelContext(store)
        let saved = try XCTUnwrap(try fresh.fetch(FetchDescriptor<CheckIn>()).first)
        XCTAssertEqual(saved.discomforts, [.knee])
        XCTAssertNil(saved.completion)
        XCTAssertNil(SessionSummary(session))
        XCTAssertEqual(person.lastTime, .sore("膝盖"))
        session.recordFeedback(.easy, [.none], completion: .partial)
        try store.mainContext.save()
        XCTAssertEqual(try ModelContext(store).fetch(FetchDescriptor<CheckIn>()).map(\.completion), [.partial])
    }

    func testEarlyDiscomfortSurvivesWithoutCountingTraining() throws {
        for second in [10, 100] {
            person.stoppedBeforeTrainingAt = nil
            let workout = controller(at: second)
            workout.pause()
            workout.reportDiscomfort()
            XCTAssertNil(workout.outcome)
            workout.askIfUnwell()
            workout.reportDiscomfort()
            let fresh = ModelContext(store)
            let saved = try XCTUnwrap(try fresh.fetch(FetchDescriptor<Person>()).first)
            XCTAssertEqual(saved.lastTime, .previousStop)
            XCTAssertTrue(TrainingLog(saved).days.isEmpty)
            XCTAssertThrowsError(try saved.nextProgram())
            XCTAssertNoThrow(try saved.nextProgram(symptomsResolved: true))
            XCTAssertNil(WorkoutProgress.load(from: defaults))
        }
    }

    func testEarlyRestWaitsForManualResume() throws {
        let workout = controller(at: 190)
        workout.pause()
        workout.restEarly()
        XCTAssertTrue(workout.session?.restedEarly == true)
        XCTAssertNotNil(workout.timer.restUntil)
        XCTAssertNil(PlayerScene(workout.timer).rep)
        let remaining = workout.timer.remaining
        workout.advance(by: .seconds(10))
        XCTAssertEqual(workout.timer.remaining, remaining)
        XCTAssertEqual(workout.timer.state, .paused)
        workout.resume()
        workout.advance(by: .seconds(10))
        XCTAssertEqual(workout.timer.state, .running)
        XCTAssertNotNil(workout.timer.restUntil)
    }
}
