import XCTest
import SwiftData
@testable import ParentStrength

final class WorkoutTests: XCTestCase {
    func testBeginnerV1() {
        let plan = BeginnerV1.intervals
        XCTAssertEqual(plan.reduce(0) { $0 + $1.seconds }, 1080)
        XCTAssertEqual(BeginnerV1.exercises.map(\.name), [
            "椅子起立", "墙面/桌面斜板俯卧撑", "扶桌单臂哑铃划船",
            "髋铰链/轻哑铃罗马尼亚硬拉", "扶椅双脚提踵", "单侧持重站立"
        ])
        var expected = [Interval(phase: .preparation, seconds: 60),
                        Interval(phase: .warmup, seconds: 165)]
        for round in 1...2 {
            for (i, exercise) in BeginnerV1.exercises.enumerated() {
                expected.append(Interval(phase: .work(round: round, exercise: exercise), seconds: 45))
                if i < 5 { expected.append(Interval(phase: .transition(round: round), seconds: 15)) }
            }
            if round == 1 { expected.append(Interval(phase: .rest, seconds: 45)) }
        }
        expected.append(Interval(phase: .cooldown, seconds: 120))
        XCTAssertEqual(plan, expected)
    }

    func testPauseResumePreservesFractionalTime() {
        var timer = WorkoutTimer()
        timer.advance(by: .seconds(30))
        XCTAssertEqual(timer.countdown, 60)
        timer.start()
        timer.advance(by: .milliseconds(59500))
        XCTAssertEqual(timer.countdown, 1)
        timer.pause()
        timer.advance(by: .seconds(100))
        XCTAssertEqual(timer.remaining, .milliseconds(500))
        timer.resume()
        timer.advance(by: .milliseconds(500))
        XCTAssertEqual(timer.current?.phase, .warmup)
        XCTAssertEqual(timer.countdown, 165)
    }

    func testSkipWhileRunningAndPaused() {
        var timer = WorkoutTimer()
        timer.start()
        timer.advance(by: .seconds(20))
        timer.skip()
        XCTAssertEqual(timer.countdown, 165)
        XCTAssertEqual(timer.state, .running)
        timer.pause()
        timer.skip()
        XCTAssertEqual(timer.state, .paused)
        XCTAssertEqual(timer.index, 2)
        XCTAssertEqual(timer.countdown, 45)
        XCTAssertEqual(timer.skippedCount, 2)
    }

    func testDelayedTickAndTerminalState() {
        var timer = WorkoutTimer()
        timer.start()
        timer.advance(by: .seconds(571))
        XCTAssertEqual(timer.current?.phase, .rest)
        XCTAssertEqual(timer.countdown, 44)
        timer.advance(by: .seconds(509))
        timer.skip()
        timer.resume()
        timer.advance(by: .seconds(1))
        XCTAssertEqual(timer.state, .finished)
        XCTAssertNil(timer.current)
        XCTAssertEqual(timer.countdown, 0)
        XCTAssertEqual(timer.skippedCount, 0)
    }

    func testSkipLastInterval() {
        var timer = WorkoutTimer()
        timer.start()
        timer.advance(by: .seconds(960))
        XCTAssertEqual(timer.current?.phase, .cooldown)
        timer.skip()
        XCTAssertEqual(timer.state, .finished)
    }

    @MainActor
    func testStoredCheckIn() throws {
        let container = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let session = WorkoutSession(person: Person())
        container.mainContext.insert(session)
        session.checkIn = CheckIn(difficulty: .easy, discomfort: .none, completion: .full)
        try container.mainContext.save()
        let context = ModelContext(container)
        let person = try XCTUnwrap(context.fetch(FetchDescriptor<Person>()).first)
        XCTAssertEqual(person.roleKey, "")
        XCTAssertEqual(person.sessions?.first?.checkIn?.completion, .full)
    }
}
