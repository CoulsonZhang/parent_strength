import XCTest
@testable import ParentStrength

final class MutedPreviewTests: XCTestCase {
    private func walk(_ check: (WorkoutTimer) -> Void) throws {
        let base = try WorkoutPlan.practice(.weekThree, alternate: true).compose(stage: .weekThree)
        let ongoing = try WorkoutPlan.practice(.ongoing, alternate: false).compose(stage: .ongoing)
        for program in [try WorkoutPlan.a.compose(), base, ongoing,
                        base.replacingBalance(.toeTaps), base.replacingBalance(.sideSteps)] {
            var timer = WorkoutTimer(intervals: program.intervals)
            timer.start()
            while timer.current != nil {
                check(timer)
                timer.advance(by: .seconds(1))
            }
        }
    }

    func testOnsetAndPersistenceMatchRecordedLines() throws {
        let keys = ["wallPush":"push", "chairStand":"stand", "wallHinge":"wall", "hinge":"hinge",
                    "tandem":"tandem", "heelRaise":"heel", "toeTaps":"toeTaps", "sideSteps":"sideSteps"]
        var seen = Set<String>()
        try walk { timer in
            guard timer.change == .watch, let id = timer.upcoming?.id, let stem = keys[id] else { return }
            let start = id == "wallPush" ? 10 : 9
            if timer.countdown == start {
                XCTAssertEqual(VoiceScript.line(timer, timer.elapsed)?.id, stem + ".tip")
                seen.insert(id)
            }
            let text = VoiceScript.lines[stem + ".tip"]
            XCTAssertNotNil(text)
            XCTAssertEqual(timer.previewTip(muted: true), timer.countdown <= start ? text : nil)
        }
        XCTAssertEqual(seen, Set(keys.keys))
    }

    func testReadyAndOtherPhasesClear() throws {
        var ready = false
        try walk { timer in
            if timer.change == .ready && timer.countdown == 5 { ready = true }
            if timer.change != .watch { XCTAssertNil(timer.previewTip(muted: true)) }
        }
        XCTAssertTrue(ready)
    }

    func testVoiceOnNeverShows() throws {
        try walk { XCTAssertNil($0.previewTip(muted: false)) }
    }

    func testRowRemainsVoiceOnly() throws {
        var heardKey = false
        try walk { timer in
            guard timer.change == .watch, timer.upcoming?.id == "row" else { return }
            if VoiceScript.line(timer, timer.elapsed)?.id == "row.tip" { heardKey = true }
            XCTAssertNil(timer.previewTip(muted: true))
        }
        XCTAssertTrue(heardKey)
    }
}
