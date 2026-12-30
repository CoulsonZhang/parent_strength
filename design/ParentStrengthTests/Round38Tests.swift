import SwiftUI
import XCTest
@testable import ParentStrength

/// The new opening, and the two P1 items of PLAN36.md: watching first in the warm-up, and pages that follow the phone's text size.
@MainActor
final class Round38Tests: XCTestCase {
    // MARK: Opening

    func testRoleIsNotAskedAndTheGreetingIsNotAQuestion() {
        XCTAssertFalse(MVP.asksRole)
        XCTAssertEqual(VoiceScript.hello, "您好，我陪您练。咱们慢慢来。")
        XCTAssertFalse(VoiceScript.lines.values.contains { $0.contains("听得见") })
    }

    func testOpeningPagesHaveTheApprovedButtons() {
        let expected: [Int: Set<String>] = [1: ["开始"], 5: ["返回", "先不听", "听一听"], 6: ["返回", "声音太小", "听清楚了"]]
        for (id, keys) in expected { for se in [false, true] {
            XCTAssertEqual(Set(WindowLayout.of(id, se).items.filter { $0.button == true }.compactMap(\.key)), keys, "\(id) \(se)")
        } }
    }

    // MARK: Warm-up

    private func warmUp() throws -> WorkoutTimer {
        var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(.ongoing, alternate: false).compose(stage: .ongoing).intervals)
        timer.start()
        while timer.current?.phase != .warmup { timer.advance(by: .seconds(1)) }
        return timer
    }

    func testEveryWarmUpMoveIsWatchedForFiveSecondsOnly() throws {
        var timer = try warmUp()
        let moves = try XCTUnwrap(timer.current?.moves)
        XCTAssertEqual(moves.count, 5)
        for (i, move) in moves.enumerated() {
            XCTAssertEqual(timer.smallMoveIndex, i)
            XCTAssertTrue(timer.previewsWarmUp, move.name)
            XCTAssertEqual(timer.guidance, move.name)
            timer.advance(by: .milliseconds(4999))
            XCTAssertTrue(timer.previewsWarmUp, move.name)
            timer.advance(by: .milliseconds(1))
            XCTAssertFalse(timer.previewsWarmUp, move.name)
            XCTAssertNil(timer.previewSupport)
            timer.advance(by: .seconds(SmallMove.seconds - 5))
        }
        XCTAssertNotEqual(timer.current?.phase, .warmup)
    }

    func testSupportIsShownWhereAWallOrTableIsNeeded() throws {
        var timer = try warmUp(), shown: [String?] = []
        for _ in 0..<5 { shown.append(timer.previewSupport); timer.advance(by: .seconds(SmallMove.seconds)) }
        XCTAssertEqual(shown, [nil, "面对墙站好", "双手扶稳桌子", nil, nil])
    }

    func testFirstMoveSaysToWatchAndTotalsAreUnchanged() throws {
        XCTAssertEqual(VoiceScript.lines["warm.march"], "先看，别跟。原地踏步。")
        let totals = try [PracticeStage.introduction, .weekThree, .ongoing].map { stage in
            try WorkoutPlan.practice(stage, alternate: false).compose(stage: stage).intervals.reduce(0) { $0 + $1.seconds }
        }
        XCTAssertEqual(totals, [1080, 1380, 1380])
    }

    func testCoolDownIsNotAWarmUpPreview() throws {
        var timer = try warmUp()
        while timer.current?.phase != .cooldown { timer.advance(by: .seconds(1)) }
        XCTAssertFalse(timer.previewsWarmUp)
        XCTAssertNil(timer.previewSupport)
    }

    // MARK: Large text

    func testLargePagesKeepEveryButtonOnce() {
        for id in LargeTextPage.pages { for se in [false, true] where !se || WindowLayout.hasSmall(id) {
            let layout = WindowLayout.of(id, se), actions = LargeTextPage.actions(layout, id, words: [:], disabled: [])
            XCTAssertEqual(actions.compactMap(\.item.key).sorted(), Array(Set(layout.items.filter { $0.button == true }.compactMap(\.key))).sorted(), "\(id) \(se)")
            XCTAssertFalse(actions.contains { $0.words.isEmpty })
        } }
    }

    func testUrgentAnswersComeFirstAndNoneIsLost() {
        for se in [false, true] {
            let all = LargeTextPage.actions(.of(42, se), 42, words: [:], disabled: ["下一步"])
            let answers = LargeTextPage.answers(all).compactMap(\.item.key)
            XCTAssertEqual(Array(answers.prefix(2)), ["胸口痛\n喘不上气", "头晕"])
            XCTAssertEqual(Set(answers).union(["返回", "下一步"]), Set(all.compactMap(\.item.key)))
            XCTAssertEqual(all.first { $0.item.key == "下一步" }?.words, "先选一个")
        }
    }

    func testTextGrowsWithTheSettingAndStopsAtTheCeiling() {
        let sizes = [DynamicTypeSize.large, .xLarge, .xxxLarge, .accessibility2, .accessibility5].map { LargeTextPage.size(24, upTo: 53, $0) }
        XCTAssertEqual(sizes, sizes.sorted())
        XCTAssertEqual(sizes.first, 24)
        XCTAssertGreaterThan(sizes[1], 24)
        XCTAssertEqual(sizes.last, 53)
        XCTAssertEqual(LargeTextPage.size(60, upTo: 53, .large), 60) // never smaller than the drawn page
    }

    func testLinesBreakBetweenPhrases() {
        func lines(_ s: String, _ size: CGFloat) -> [String] { LargeTextPage.broken(s, size: size, bold: true, width: 335).components(separatedBy: "\n") }
        XCTAssertEqual(lines("胸口痛、喘不上气、快要晕倒", 53), ["胸口痛、", "喘不上气、", "快要晕倒"])
        XCTAssertEqual(lines("告诉家里人一声。", 53), ["告诉家里人", "一声。"])
        XCTAssertEqual(lines("告诉家里人一声。", 24), ["告诉家里人一声。"])
    }
}
