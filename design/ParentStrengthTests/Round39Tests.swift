import XCTest
@testable import ParentStrength

/// The warm-up: watch, then join in, with the figure and the voice doing the same thing at the same second.
@MainActor
final class Round39Tests: XCTestCase {
    private func eachWarmUpSecond(_ check: (WorkoutTimer, Int, Int, CoachScript.Line?) throws -> Void) throws {
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] {
            for alternate in [false, true] {
                var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage).intervals)
                timer.start()
                while timer.current?.phase != .warmup { timer.advance(by: .seconds(1)) }
                for t in 0..<150 {
                    try check(timer, t / SmallMove.seconds, t % SmallMove.seconds, VoiceScript.line(timer, timer.elapsed))
                    timer.advance(by: .seconds(1))
                }
            }
        }
    }

    func testVoiceSaysWatchWhileTheScreenDoesAndThenInvites() throws {
        try eachWarmUpSecond { timer, move, second, line in
            switch second {
            case 0:
                XCTAssertTrue(timer.previewsWarmUp)
                XCTAssertTrue(line?.text.hasPrefix("先看，别跟。") == true, "move \(move)")
                if let support = timer.previewSupport { XCTAssertTrue(line?.text.contains(support) == true, support) }
            case 1..<5:
                XCTAssertTrue(timer.previewsWarmUp)
                XCTAssertNil(line, "move \(move) speaks while watching")
            case 5:
                XCTAssertFalse(timer.previewsWarmUp)
                XCTAssertTrue(line?.text.hasPrefix("来，跟着") == true, "move \(move)")
            default:
                XCTAssertFalse(line?.text.contains("别跟") == true)
            }
        }
    }

    /// Cue, frame with full motion, frame with Reduce Motion, at every second something begins. From Codex round 39b.
    func testEveryCueMeetsItsPose() throws {
        let beats: [Int: (cue: String?, stem: String, full: Int, reduced: Int)] = [
            5: ("warm.march.go", "marchStep_right", 0, 8),
            34: (nil, "fingerMarch", 0, 0), 35: ("warm.finger.1", "fingerMarch", 0, 8),
            42: ("warm.finger.2", "fingerMarch", 8, 8), 52: ("warm.finger.3", "fingerMarch", 8, 0),
            64: (nil, "weightShift_right", 0, 0), 65: ("warm.shift.1", "weightShift_right", 0, 8),
            69: ("warm.center", "weightShift_right", 8, 0), 71: ("warm.shift.3", "weightShift_left", 0, 8),
            75: ("warm.center", "weightShift_left", 8, 0), 77: ("warm.shift.2", "weightShift_right", 0, 8),
            81: ("warm.center", "weightShift_right", 8, 0), 83: ("warm.shift.3", "weightShift_left", 0, 8),
            87: ("warm.shift.4", "weightShift_left", 8, 0), 89: (nil, "weightShift_left", 0, 0),
            95: ("warm.hinge.go", "tableHinge", 0, 0), 97: (nil, "tableHinge", 0, 0),
            98: ("wall.back", "tableHinge", 0, 8), 102: (nil, "tableHinge", 8, 8), 103: ("wall.up", "tableHinge", 8, 0),
            125: ("warm.stand.go", "stand", 0, 0), 127: (nil, "stand", 0, 0), 128: ("stand.up", "stand", 0, 8),
            130: (nil, "stand", 8, 8), 131: ("stand.down", "stand", 8, 0), 135: (nil, "stand", 0, 8), 149: (nil, "stand", 0, 0)]
        var seen = 0
        try eachWarmUpSecond { timer, move, second, line in
            let t = move * SmallMove.seconds + second
            guard let want = beats[t] else { return }
            seen += 1
            XCTAssertEqual(line?.id, want.cue, "t=\(t)")
            XCTAssertEqual(timer.pose(reduced: false), "\(want.stem)_\(want.full)", "t=\(t)")
            XCTAssertEqual(timer.pose(reduced: true), "\(want.stem)_\(want.reduced)", "t=\(t)")
        }
        XCTAssertEqual(seen, beats.count * 6)
    }

    /// The big line, the voice and the figure name the same side in the weight shift.
    func testWeightShiftNamesOneSideEverywhere() throws {
        try eachWarmUpSecond { timer, move, second, line in
            guard move == 2, second >= 5 else { return }
            let cue = TrainingWindow(timer: timer, scene: PlayerScene(timer), showCoach: true, volumeLow: false).cue
            if cue.contains("右") { XCTAssertTrue(timer.pose(reduced: true)!.hasSuffix("right_8"), "\(second)") }
            if cue.contains("左") { XCTAssertTrue(timer.pose(reduced: true)!.hasSuffix("left_8"), "\(second)") }
            guard let line, second < 27 else { return }
            for word in ["左", "右", "中间"] { XCTAssertEqual(line.text.contains(word), cue.contains(word), "\(second) \(cue)") }
        }
    }
}
