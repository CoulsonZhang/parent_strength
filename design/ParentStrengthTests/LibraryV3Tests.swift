import UIKit
import XCTest
@testable import ParentStrength

final class LibraryV3Tests: XCTestCase {
    func testMappingAndExclusions() throws {
        XCTAssertEqual(ExerciseLibrary.catalog.map(\.number), Array(1...38))
        XCTAssertEqual((25...28).map { ExerciseLibrary.legacyID(number: $0).flatMap { ExerciseLibrary.byID[$0]?.number } },
                       [32, 25, nil, 29])
        for id in ["suitcase", "suitcaseWalk", "wallReach", "toeTaps", "sideSteps", "seatedTurn"] {
            XCTAssertFalse(ExerciseLibrary.allowed(id, planVersion: 4))
        }
    }

    func testPreviousPlanWithCarryStillRestores() throws {
        var old = Array(ExerciseLibrary.current.dropLast())
        var carry = try XCTUnwrap(ExerciseLibrary.original.last)
        carry.dose = Dose(.stationary, stage: .introduction)
        carry.version = 3
        old.append(carry)
        let plan = WorkoutPlan(id: "A", version: 3, slots: old.map { .init($0.pattern, $0.id) })
        let data = try JSONEncoder().encode(plan.compose(library: old))
        let saved = try JSONDecoder().decode(SessionProgram.self, from: data)
        XCTAssertTrue(saved.isPlayable)
        XCTAssertNil(saved.intervals[1].moves)
        XCTAssertEqual(saved.exercises.last?.id, "suitcase")
        XCTAssertTrue(saved.exercises.last?.dose?.moment(at: 20)?.hint.contains("哑铃") == true)
    }

    func testFootSwitchAndFrozenSmallMoves() throws {
        for alternate in [false, true] {
            let program = try WorkoutPlan.practice(.weekThree, alternate: alternate).compose(stage: .weekThree)
            let saved = try JSONDecoder().decode(SessionProgram.self, from: JSONEncoder().encode(program))
            XCTAssertTrue(saved.isPlayable)
            XCTAssertEqual(saved.intervals[1].moves?[2].motion, "weightShift")
            XCTAssertEqual(saved.intervals.last?.moves?.first?.motion, alternate ? "neckBackStretch" : "calfStretch.right")
            var timer = WorkoutTimer(intervals: saved.intervals)
            timer.start()
            timer.advance(by: .seconds(192))
            for second in 0..<45 {
                XCTAssertEqual(timer.pace?.side, second < 20 ? .right : second < 25 ? .switching : .left)
                XCTAssertFalse(PlayerScene(timer).mirrored)
                XCTAssertFalse(timer.pace?.cue?.contains("哑铃") == true)
                XCTAssertNotNil(timer.pose(reduced: false))
                if second == 20 { XCTAssertEqual(timer.visibleCountdown, 5) }
                if second == 22 { XCTAssertEqual(timer.pose(reduced: false), "tandem_left_0") }
                timer.advance(by: .seconds(1))
            }
        }
    }

    @MainActor
    func testAllMotionTracks() {
        XCTAssertEqual(WindowMotion.tracks.count, 21) // Round 40: three .follow tracks for the warm-up
        var names = Set<String>()
        for (key, segments) in WindowMotion.tracks {
            let duration = key.hasPrefix("freeHinge") ? 7 : ["toeTaps", "sideSteps", "tandem"].contains(key) ? 45 : 30
            XCTAssertEqual(segments.reduce(0) { $0 + $1.seconds }, duration)
            for segment in segments {
                let stem = String(key.split(separator: ".")[0]) + (segment.side.isEmpty ? "" : "_" + segment.side)
                for frame in 0...8 { names.insert("window_min_\(stem)_\(frame)") }
            }
            for second in 0..<duration {
                let pose = WindowMotion.pose(key, at: Double(second), reduced: true)
                XCTAssertTrue(["0", "8", key == "sideSteps" ? "4" : "8"].contains(String(pose?.suffix(1) ?? "")))
            }
        }
        XCTAssertEqual(names.count, 198)
        for name in names { XCTAssertNotNil(UIImage(named: name), name) }
    }
}
