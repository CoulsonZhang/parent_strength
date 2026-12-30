import SwiftData
import UIKit
import XCTest
@testable import ParentStrength

/// The fixes from the Round 30 design review.
@MainActor
final class Round31Tests: XCTestCase {
    private var store: ModelContainer!
    private var defaults: UserDefaults!
    private var spoken: [String] = []

    override func setUp() async throws {
        store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        defaults = UserDefaults(suiteName: "Round31Tests")
        defaults.removePersistentDomain(forName: "Round31Tests")
        spoken = []
    }

    private func controller(at milliseconds: Int) -> WorkoutController {
        let person = Person()
        store.mainContext.insert(person)
        let workout = WorkoutController(person: person, context: store.mainContext, defaults: defaults,
                                        say: { [weak self] in self?.spoken.append($0.text) }, hush: {})
        workout.start()
        for _ in 0..<(milliseconds / 100) { workout.advance(by: .milliseconds(100)) }
        return workout
    }

    private func plans() throws -> [(PracticeStage, SessionProgram)] {
        try [PracticeStage.introduction, .weekThree, .ongoing].flatMap { stage in
            try [false, true].map { (stage, try WorkoutPlan.practice(stage, alternate: $0).compose(stage: stage)) }
        }
    }

    // MARK: P1-1

    func testNoTrainingScreenShowsBreaths() throws {
        for (_, program) in try plans() {
            for supported in [nil, SupportedMove.toeTaps, .sideSteps] {
                var timer = WorkoutTimer(intervals: program.replacingBalance(supported).intervals)
                timer.start()
                while timer.state == .running {
                    let scene = PlayerScene(timer)
                    let window = TrainingWindow(timer: timer, scene: scene, showCoach: true, volumeLow: false)
                    for low in [false, true] {
                        let id = PlayerView.layout(timer, scene, volumeLow: low)
                        var shown = Array(PlayerView.words(timer, scene, cue: window.cue, layout: id).values)
                        shown += [timer.guidance, timer.changeTitle, scene.hint, scene.name, scene.action].compactMap { $0 }
                        shown += [false, true].flatMap { WindowLayout.of(id, $0).items.compactMap(\.text) }
                        for text in shown { XCTAssertFalse(text.contains("息"), text) }
                    }
                    timer.advance(by: .seconds(1))
                }
            }
        }
    }

    func testHoldsCountDownToOneInSeconds() throws {
        for (_, program) in try plans() {
            var timer = WorkoutTimer(intervals: program.intervals)
            timer.start()
            var run: [Int] = [], runs: [[Int]] = []
            while timer.state == .running {
                if let left = timer.holdSeconds {
                    if let last = run.last, left != last - 1 { runs.append(run); run = [] }
                    run.append(left)
                    let scene = PlayerScene(timer), id = PlayerView.layout(timer, scene, volumeLow: false)
                    XCTAssertEqual(PlayerView.words(timer, scene, cue: "", layout: id)[2], "\(left)")
                    XCTAssertTrue(WindowLayout.of(id, false).items.contains { $0.text == "秒" })
                } else if !run.isEmpty { runs.append(run); run = [] }
                timer.advance(by: .seconds(1))
            }
            if !run.isEmpty { runs.append(run) }
            // Two feet in two rounds, then four stretches of 20 seconds.
            let tandem = try XCTUnwrap(program.exercises.first?.dose?.sideSeconds)
            XCTAssertEqual(runs.map { $0.first! }, [tandem, tandem, tandem, tandem, 20, 20, 20, 20])
            XCTAssertTrue(runs.allSatisfy { $0.last == 1 })
        }
    }

    // MARK: P1-2

    func testResumeRestartsTheRepetitionFromTheStartingPose() {
        // Wall push starts at 300 with seven seconds each. 310.5 is the middle of the second one.
        let workout = controller(at: 310_500)
        XCTAssertEqual(workout.timer.pace?.rep, 2)
        let sets = workout.timer.guidedSets
        workout.pause()
        workout.resume()
        XCTAssertEqual(workout.resumeCount, 10)
        XCTAssertEqual(workout.timer.startPose, "push_0")
        XCTAssertEqual(workout.timer.preciseTime, 7, accuracy: 0.001)
        XCTAssertLessThan(workout.timer.guidedSets, sets)
        workout.advance(by: .milliseconds(9900))
        XCTAssertEqual(workout.stage, .resuming)
        workout.advance(by: .milliseconds(100))
        XCTAssertEqual(workout.stage, .training)
        XCTAssertEqual(spoken.last, "第二次")
        // Pausing twice does not go back twice.
        workout.pause()
        workout.resume()
        XCTAssertEqual(workout.timer.preciseTime, 7, accuracy: 0.001)
        workout.advance(by: .seconds(10))
        while workout.outcome == nil { workout.advance(by: .milliseconds(100)) }
        XCTAssertEqual(workout.session?.activeSeconds, 1080)
        XCTAssertEqual(workout.timer.guidedSets, 12, accuracy: 0.0001)
    }

    func testRowingGetsFifteenSecondsAndTheRightHand() {
        // Rowing starts at 365: right to 395, change hands to 400, then left.
        for (time, pose) in [(368_000, "row_0"), (397_000, "row_left_0"), (404_000, "row_left_0")] {
            let workout = controller(at: time)
            workout.pause()
            workout.resume()
            XCTAssertEqual(workout.resumeCount, 15)
            XCTAssertEqual(workout.timer.startPose, pose)
        }
        let walking = controller(at: 340_000)
        XCTAssertEqual(walking.timer.upcoming?.id, "row")
        walking.pause()
        walking.resume()
        XCTAssertEqual(walking.resumeCount, 15)
    }

    func testTheLastRepetitionIsAnnouncedAgain() {
        // The fifth chair stand runs from 273 to 280. Its announcement came before it began.
        let workout = controller(at: 275_000)
        XCTAssertEqual(workout.timer.pace?.rep, 5)
        workout.pause()
        workout.resume()
        workout.advance(by: .seconds(10))
        XCTAssertEqual(spoken.last, VoiceScript.lines["rep.last"])
        XCTAssertEqual(workout.timer.pace?.rep, 5)
    }

    func testAHoldKeepsItsPlaceAndEveryStartPoseHasAPicture() throws {
        let hold = controller(at: 196_000)
        let left = hold.timer.remaining
        hold.pause()
        hold.resume()
        XCTAssertEqual(hold.timer.remaining, left)
        XCTAssertEqual(hold.timer.startPose, "tandem_right_0")
        for (_, program) in try plans() {
            for supported in [nil, SupportedMove.toeTaps, .sideSteps] {
                var timer = WorkoutTimer(intervals: program.replacingBalance(supported).intervals)
                timer.start()
                while timer.state == .running {
                    var copy = timer
                    copy.restartRepetition()
                    let name = "window_min_" + copy.startPose
                    XCTAssertTrue(UIImage(named: name) != nil || Bundle.main.path(forResource: name, ofType: "png") != nil, name)
                    XCTAssertGreaterThan(copy.resumeSeconds, 9)
                    timer.advance(by: .seconds(1))
                }
            }
        }
    }

    // MARK: P1-3, P1-4, P1-7, P1-8 and the P2 wording

    func testCoolDownStartsWhereTheFirstStretchIs() throws {
        for (_, program) in try plans() {
            var timer = WorkoutTimer(intervals: program.intervals)
            timer.start()
            timer.advance(by: .seconds(program.intervals.dropLast(2).reduce(0) { $0 + $1.seconds }))
            let table = program.plan.id == "A"
            XCTAssertEqual(timer.current?.seconds, 15)
            XCTAssertEqual(timer.coolsDownStanding, table)
            XCTAssertEqual(timer.pose(reduced: false), table ? "tandem_right_0" : "sit")
            XCTAssertEqual(timer.changeTitle, table ? "扶稳桌子" : "坐下，准备放松")
            let line = try XCTUnwrap(VoiceScript.line(timer, 0)?.text)
            XCTAssertTrue(line.contains(table ? "扶稳桌子" : "坐下"), line)
            XCTAssertFalse(table && line.contains("坐"), line)
        }
    }

    func testReviewedWordsOnBothSizes() {
        func words(_ id: Int, _ se: Bool) -> [String] { WindowLayout.of(id, se).items.compactMap(\.text) }
        for se in [false, true] {
            XCTAssertTrue(words(65, se).contains("已经好了，可以练"))
            XCTAssertEqual(WindowLayout.of(65, se).items.filter { $0.button == true }.sorted { $0.y < $1.y }.compactMap(\.key),
                           ["返回", "还不舒服，今天歇着", "胸口痛过，或者头晕过", "已经好了，可以练"])
            XCTAssertTrue(words(63, se).contains("今天练过了\n歇一天，再练更好"))
            XCTAssertTrue(words(97, se).contains("还是没记上"))
            XCTAssertTrue(words(91, se).contains("对一遍，再输一次。\n还不行，请家里人换新的"))
            XCTAssertTrue(words(29, se).contains("声音太小，按音量键"))
            let prep = WindowLayout.of(11, se).items
            let labels = prep.filter { $0.edge != nil && $0.key == nil }.sorted { $0.y < $1.y }
            XCTAssertEqual(labels.count, 3)
            XCTAssertTrue(words(11, se).contains("稳桌子、哑铃、水"))
            XCTAssertFalse(labels[0].rect.insetBy(dx: -4, dy: -4).intersects(labels[1].rect))
            XCTAssertGreaterThan(labels[1].x, 20)
        }
    }

    func testTheWrongRolePageFitsASmallPhone() throws {
        XCTAssertTrue(WindowLayout.hasSmall(72))
        let items = WindowLayout.of(72, true).items
        let buttons = items.filter { $0.button == true }.sorted { $0.y < $1.y }
        XCTAssertEqual(buttons.count, 3)
        XCTAssertEqual(buttons.last?.rect.maxY, 667 - 16)
        let window = try XCTUnwrap(items.first { $0.name == "pane_ghost" })
        XCTAssertEqual(window.h, 150)
        XCTAssertEqual(window.y, 40) // 20 pt under a 20 pt status bar
    }

    func testChoicesWaitUntilSomethingIsChosen() {
        for (id, key) in WindowArt.gated {
            XCTAssertTrue(WindowArt.waits(id, key, [key]))
            XCTAssertFalse(WindowArt.waits(id, key, []))
            for se in [false, true] { XCTAssertTrue(WindowLayout.of(id, se).items.contains { $0.button == true && $0.key == key }) }
        }
    }
}
