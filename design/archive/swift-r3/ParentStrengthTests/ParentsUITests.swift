import SwiftData
import XCTest
@testable import ParentStrength

@MainActor
final class ParentsUITests: XCTestCase {
    private var store: ModelContainer!
    private var defaults: UserDefaults!
    private var spoken: [String] = []

    override func setUp() async throws {
        store = try ModelContainer(for: Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        defaults = UserDefaults(suiteName: "ParentsUITests")
        defaults.removePersistentDomain(forName: "ParentsUITests")
        spoken = []
    }

    private func controller(_ role: Person.Role = .father, at seconds: Int = 0) -> WorkoutController {
        let workout = WorkoutController(role: role, context: store.mainContext, defaults: defaults,
                                        say: { [weak self] in self?.spoken.append($0.text) }, hush: {})
        workout.start()
        // Small steps, like the real clock.
        for _ in 0..<(seconds * 5) { workout.advance(by: .milliseconds(200)) }
        return workout
    }

    private var sessions: [WorkoutSession] {
        (try? store.mainContext.fetch(FetchDescriptor<WorkoutSession>())) ?? []
    }

    func testScriptFollowsDesignTimeline() {
        let workout = controller(at: 1080)
        XCTAssertEqual(spoken.first?.hasPrefix("爸爸，咱们开始了。"), true)
        XCTAssertEqual(spoken.last, CoachScript.finish.text)
        XCTAssertEqual(spoken.filter { $0 == "开始。" }.count, 8)
        XCTAssertEqual(spoken.filter { $0 == "换左边。" }.count, 4)
        XCTAssertEqual(spoken.filter { $0 == "三、二、一。" }.count, 12)
        XCTAssertTrue(spoken.contains("好，停。下一个，推墙俯卧撑。面对墙，双手扶墙。"))
        XCTAssertTrue(spoken.contains("热身做完了。第一个动作，椅子起立。坐到椅子前半边，脚踩稳。"))
        guard case .checkIn = workout.outcome else { return XCTFail("no check-in") }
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
        XCTAssertEqual(workout.timer.visibleCountdown, 45)
        XCTAssertEqual(workout.timer.placeName, "椅子起立")
        XCTAssertEqual(workout.session?.skippedExercises.count, 0)
        workout.skip()
        workout.advance(by: .seconds(15))
        XCTAssertFalse(workout.canUndo)
    }

    func testSmallMoveSkipStaysInsideWarmup() {
        let workout = controller(at: 70)
        workout.skip()
        XCTAssertEqual(workout.timer.current?.phase, .warmup)
        XCTAssertEqual(workout.timer.placeName, "转转肩膀")
        XCTAssertEqual(workout.timer.visibleCountdown, 30)
        workout.undoSkip()
        XCTAssertEqual(workout.timer.placeName, "原地踏步")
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
        let second = WorkoutController(role: progress.role, context: store.mainContext, defaults: defaults,
                                       say: { _ in }, hush: {})
        XCTAssertTrue(second.restore(progress))
        XCTAssertEqual(second.timer.placeName, "椅子起立")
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
        let dad = Person(role: .father)
        // Sunday 27th, then Monday 28th twice.
        let log = TrainingLog([date(27), date(28), date(28, 18)].map { WorkoutSession(person: dad, startedAt: $0) },
                              calendar: calendar)
        XCTAssertEqual(log.count(.father, in: .weekOfYear, of: date(29)), 1)
        XCTAssertEqual(log.count(.father, in: .month, of: date(29)), 2)
        XCTAssertFalse(log.hasRecords(.mother))
        XCTAssertEqual(HomeView.status(.father, log: log, now: date(29)), "这周练了 1 次")
        XCTAssertEqual(HomeView.status(.mother, log: log, now: date(29)), "点这里开始")
        // 1 December 2026 is a Tuesday.
        let weeks = CalendarView.weeks(of: date(1), calendar: calendar)
        XCTAssertEqual(weeks.count, 5)
        XCTAssertNil(weeks[0][0])
        XCTAssertEqual(weeks[0][1], calendar.startOfDay(for: date(1)))
        XCTAssertEqual(weeks.joined().compactMap { $0 }.count, 31)
    }

    func testNoneExcludesSymptoms() {
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.none]), [.knee])
        XCTAssertEqual(CheckInView.toggled(.none, in: [.knee, .other]), [.none])
        XCTAssertEqual(CheckInView.toggled(.knee, in: [.knee]), [])
    }
}
