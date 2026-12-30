import XCTest
@testable import ParentStrength

/// COPY41.md: what the family pages may promise and conclude, and the wall-push preview.
@MainActor
final class Round41Tests: XCTestCase {
    private let mother = FamilyFixture.mother
    private func board(_ dates: [Date]?, heard: Date? = nil, now: Date = FamilyFixture.now) -> MemberBoard {
        MemberBoard.build(members: [FamilyFixture.elders[0]], cache: dates.map { [mother: FamilyFixture.rows(mother, $0)] } ?? [:],
                          heard: heard.map { [mother: $0] } ?? [:], now: now, calendar: FamilyFixture.calendar)[0]
    }
    private func words(_ id: Int, _ se: Bool) -> String { WindowLayout.of(id, se).items.compactMap(\.text).joined(separator: "\n") }

    /// No records means no message. It never means that nobody trained.
    func testEmptyRecordsAreNotReadAsNotTraining() {
        let waiting = board([]), old = board([FamilyFixture.date(2026, 12, 20)]), unread = board(nil)
        XCTAssertEqual(waiting.status, "接上了，还没收到练习消息")
        for item in [waiting, old, unread] {
            for text in [item.status, item.countText, item.windowCount, MemberBoard.headline([item], failed: false)] {
                for word in ["没练", "没开始", "还没有", "0 次"] { XCTAssertFalse(text.contains(word), text) }
            }
        }
    }

    func testAMonthWithoutRecordsIsNotCountedAsZero() {
        func line(_ dates: [Date]) -> String { MemberDetailView(board: board(dates), save: { _ in }, back: {}).monthLine }
        XCTAssertEqual(line([FamilyFixture.date(2026, 12, 20)]), "一月，没收到练习消息")
        XCTAssertEqual(line([FamilyFixture.now]), "一月，练了 1 次")
    }

    func testOldRecordsCarryTheirDateAndAFailureSaysSo() {
        XCTAssertEqual(board([FamilyFixture.date(2026, 12, 20)]).lastSeen, "12 月 20 日练过")
        XCTAssertEqual(board([FamilyFixture.now]).lastSeen, "今天练过")
        XCTAssertNil(board([]).lastSeen)
        XCTAssertNil(board(nil).lastSeen)
        for text in [MemberBoard.headline([board([FamilyFixture.now])], failed: true), MemberBoard.headline([board(nil)], failed: false)] {
            XCTAssertEqual(text, "现在看不到新记录，稍后再试")
        }
        for se in [false, true] {
            XCTAssertTrue(words(95, se).contains("现在看不到新记录"))
            // The read can fail with a network, too.
            XCTAssertFalse(words(95, se).contains("没有网"))
        }
    }

    func testConsentSaysExactlyWhatIsSharedAndWhatIsNot() {
        for se in [false, true] {
            let page = words(76, se)
            for part in ["只能看哪天练、练多久、做完没有", "哪里不舒服，不会给家里人看", "以后再有人来，也要您点头", "随时能关"] {
                XCTAssertTrue(page.contains(part), part)
            }
        }
        for layout in WindowLayout.all.values { for item in layout.items { XCTAssertFalse(item.text?.contains("谁也看不到") == true) } }
    }

    func testInviteResultUsesTheNameAndPromisesOnlyWhatIsShared() {
        XCTAssertTrue(InviteView.acceptedNote("妈妈", shares: true).hasPrefix("妈妈练过以后，这里能看到哪天练、练多久、做完没有。"))
        XCTAssertFalse(InviteView.acceptedNote("妈妈", shares: false).contains("能看到"))
        for text in [InviteView.declinedAdvice("妈妈"), InviteView.acceptedNote("妈妈", shares: true)] { XCTAssertFalse(text.contains("TA")) }
    }

    /// The tip 慢慢靠近墙 falls inside the lean. The voice is over before the figure pushes away.
    func testWallPushTipMeetsItsPose() throws {
        var seen = 0
        for stage in [PracticeStage.introduction, .weekThree, .ongoing] { for alternate in [false, true] {
            var timer = WorkoutTimer(intervals: try WorkoutPlan.practice(stage, alternate: alternate).compose(stage: stage).intervals)
            timer.start()
            while timer.state == .running {
                if timer.upcoming?.id == "wallPush", timer.change == .watch {
                    let t = 13 - timer.countdown
                    XCTAssertEqual(VoiceScript.line(timer, timer.elapsed)?.id, [0: "push.next", 3: "push.tip"][t], "\(t)")
                    // Still, leaning in for four seconds, holding for one, then pushing away.
                    let full = [0: 0, 1: 0, 2: 1, 3: 4, 4: 7, 5: 8, 6: 8, 7: 4][t]!
                    XCTAssertEqual(timer.pose(reduced: false), "push_\(full)", "\(t)")
                    XCTAssertEqual(timer.pose(reduced: true), t < 4 ? "push_0" : "push_8", "\(t)")
                    seen += 1
                }
                timer.advance(by: .seconds(1))
            }
        } }
        XCTAssertGreaterThanOrEqual(seen, 6 * 2 * 8)
        // Estimated as in Round28Tests: 4.5 characters a second, 0.15 s a comma. Three seconds in, one to spare.
        let tip = try XCTUnwrap(VoiceScript.lines["push.tip"])
        let length = Double(tip.filter { !$0.isPunctuation }.count) / 4.5 + 0.15
        XCTAssertLessThanOrEqual(3 + length, 6)
    }

    /// Reported, not changed: no start of the six-second row lets 手肘往后拉 fall on the pull. When this fails, a fix has become possible.
    func testRowingTipCannotMeetThePullInEightSeconds() throws {
        func length(_ text: String) -> Double { Double(text.filter { !$0.isPunctuation }.count) / 4.5 + Double(text.dropLast().filter(\.isPunctuation).count) * 0.15 }
        let name = try XCTUnwrap(VoiceScript.lines["row.next"]), tip = try XCTUnwrap(VoiceScript.lines["row.tip"])
        let pull = try XCTUnwrap(tip.components(separatedBy: "，").first)
        let row = try XCTUnwrap(ExerciseLibrary.current.first { $0.id == "row" }?.dose)
        let earliestWords = length(name) + 0.33 + length(pull) + 0.15
        let latestPullEnds = Double(8 - row.secondsPerRep + row.beats[0].seconds)
        XCTAssertGreaterThanOrEqual(earliestWords, latestPullEnds)
    }
}
