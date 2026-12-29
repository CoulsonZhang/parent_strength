import SwiftData
import XCTest
@testable import ParentStrength

final class RoundTwoTests: XCTestCase {
    func testPhaseCues() throws {
        for interval in BeginnerV1.intervals {
            let event = CuePlanner.Event.phase(interval.phase)
            let start = try XCTUnwrap(CuePlanner.cue(event))
            if case let .work(round, exercise) = interval.phase {
                XCTAssertTrue(start.contains(exercise.name))
                XCTAssertTrue(start.contains("第\(round)轮"))
                XCTAssertNotNil(CuePlanner.cue(event, second: 20))
            }
            XCTAssertNil(CuePlanner.cue(event, second: 1))
            XCTAssertNil(CuePlanner.cue(event, second: interval.seconds))
        }
        XCTAssertTrue(try XCTUnwrap(CuePlanner.cue(.phase(.preparation), second: 30)).contains("立即停止"))
        XCTAssertNotNil(CuePlanner.cue(.phase(.warmup), second: 90))
        XCTAssertNotNil(CuePlanner.cue(.phase(.rest), second: 35))
    }

    func testSafetyPreemptsGuidanceAndStopPreemptsSafety() {
        let safety = CuePlanner.priority(.phase(.preparation), second: 30)
        XCTAssertGreaterThan(safety, CuePlanner.priority(.phase(.warmup)))
        XCTAssertGreaterThan(safety, CuePlanner.priority(.skip))
        XCTAssertGreaterThan(CuePlanner.priority(.stop), safety)
    }

    func testControlCues() {
        for event in [CuePlanner.Event.pause, .resume, .skip, .stop, .finish] {
            XCTAssertNotNil(CuePlanner.cue(event))
            XCTAssertNil(CuePlanner.cue(event, second: 1))
        }
        XCTAssertEqual(CuePlanner.cue(.skip), "已跳过。")
    }

    func testSkippedWorkAndStop() {
        var timer = WorkoutTimer()
        timer.start()
        timer.advance(by: .seconds(225))
        timer.skip()
        timer.skip()
        timer.pause()
        timer.skip()
        XCTAssertEqual(timer.skippedCount, 3)
        XCTAssertEqual(timer.skippedExercises, [
            SkippedExercise(round: 1, name: BeginnerV1.exercises[0].name, exerciseID: "chairStand"),
            SkippedExercise(round: 1, name: BeginnerV1.exercises[1].name, exerciseID: "wallPush")
        ])
        timer.stop()
        timer.resume()
        XCTAssertNil(timer.current)
        XCTAssertEqual(timer.state, .finished)
    }

    @MainActor
    func testDashboardFieldsAndPreferences() throws {
        let store = try ModelContainer(for: DeviceIdentity.self, Person.self, WorkoutSession.self, CheckIn.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let hidesImages = Person()
        let other = Person()
        hidesImages.showExerciseImages = false
        store.mainContext.insert(other)
        let session = WorkoutSession(person: hidesImages)
        store.mainContext.insert(session)
        session.endReason = .stopped
        session.endedAt = .now
        let skip = SkippedExercise(round: 2, name: "椅子起立")
        session.skippedExercises = [skip]
        session.checkIn = CheckIn(difficulty: .challenging, discomforts: [.none, .knee, .shoulder],
                                  completion: .stopped)
        try store.mainContext.save()
        let context = ModelContext(store)
        let saved = try XCTUnwrap(context.fetch(FetchDescriptor<WorkoutSession>()).first)
        XCTAssertEqual(saved.person?.showExerciseImages, false)
        XCTAssertEqual(try context.fetch(FetchDescriptor<Person>()).first { $0.profileID == other.profileID }?.showExerciseImages, true)
        XCTAssertNotNil(saved.person?.profileID)
        XCTAssertNotNil(saved.sessionID)
        XCTAssertNotNil(saved.endedAt)
        XCTAssertEqual(saved.endReason, .stopped)
        XCTAssertEqual(saved.skippedExercises, [skip])
        let check = try XCTUnwrap(saved.checkIn)
        XCTAssertNotNil(check.recordedAt)
        XCTAssertEqual(check.discomforts, [.knee, .shoulder])
        check.discomforts = []
        XCTAssertEqual(check.discomforts, [.none])
    }
}
