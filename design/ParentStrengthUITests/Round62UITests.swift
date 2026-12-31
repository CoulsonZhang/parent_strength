import XCTest

/// Handing the phone over: once the answer is put away, or the app has been away for a moment, only a page that says
/// nothing is left, and changing an answer takes closing the sheet and opening it again. Every launch is muted.
final class Round62UITests: XCTestCase {
    private var app: XCUIApplication!
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private enum Start: String, CaseIterable { case editing, showing, choosing }

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }
    private var shown: XCUIElement { app.staticTexts["shownFeeling"].firstMatch }
    private var cover: XCUIElement { app.descendants(matching: .any)["feedbackCover"].firstMatch }
    /// XCUITest also lists the page under the sheet. These are its words, read before the sheet opens.
    private var underneath = Set<String>()
    private func labels(_ query: XCUIElementQuery) -> [String] {
        query.allElementsBoundByIndex.map(\.label).filter { !underneath.contains($0) }
    }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.4)
        button(name).tap()
    }
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Round62-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func rate(_ name: String, line: UInt = #line) {
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch.tap()
        XCTAssertTrue(app.buttons["✓ " + name].waitForExistence(timeout: 3), name, line: line)
    }
    private func openSheet(line: UInt = #line) {
        press("说说感受", line: line)
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5), line: line)
        Thread.sleep(forTimeInterval: 1.2)
    }
    private func openChoices(line: UInt = #line) {
        button("选择动作或整次练习").tap()
        XCTAssertTrue(button("整次练习").waitForExistence(timeout: 5), line: line)
        Thread.sleep(forTimeInterval: 1.2)
    }
    private var firstMove: XCUIElement { app.scrollViews.firstMatch.buttons.element(boundBy: 1) }
    /// Returns the name of the movement picked.
    @discardableResult private func pickMove(line: UInt = #line) -> String {
        openChoices(line: line)
        let name = firstMove.label
        firstMove.tap()
        XCTAssertTrue(text(name + "怎么样").waitForExistence(timeout: 5), line: line)
        Thread.sleep(forTimeInterval: 1.2)
        return name
    }
    /// 喜欢 for the whole workout and 疼了 for one movement. Ends on the whole workout, freshly opened.
    private func recordBoth() -> String {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES", "-demo", "checkin"]
        app.launch()
        for name in ["正好", "下一步", "没有", "全都做了", "好了"] { press(name) }
        XCTAssertTrue(button("说说感受").waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.4)
        underneath = Set((app.staticTexts.allElementsBoundByIndex + app.buttons.allElementsBoundByIndex).map(\.label))
        XCTAssertTrue(underneath.isDisjoint(with: ["关闭", "喜欢", "疼了", "太难了", "太轻松"]))
        openSheet()
        rate("喜欢")
        let move = pickMove()
        rate("疼了")
        press("关闭")
        openSheet()
        return move
    }
    private func go(to start: Start) {
        switch start {
        case .editing: break
        case .showing:
            button("给身边人看").tap()
            XCTAssertTrue(shown.waitForExistence(timeout: 5))
        case .choosing:
            pickMove()
            openChoices()
        }
    }
    /// Exactly three things to find, by eye or by VoiceOver.
    private func onlyThePutAwayPage(_ name: String, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts["feedbackPutAway"].waitForExistence(timeout: 5), name, line: line)
        XCTAssertEqual(labels(app.staticTexts).filter { $0 != "关闭" },
                       ["已收起", "想改或删除，先点“关闭”，再点“说说感受”。"], name, line: line)
        XCTAssertEqual(labels(app.buttons), ["关闭"], name, line: line)
        XCTAssertFalse(cover.exists, name, line: line)
    }
    private func nothingUnderTheCover(_ name: String, line: UInt = #line) {
        XCTAssertTrue(cover.waitForExistence(timeout: 5), name, line: line)
        XCTAssertEqual(labels(app.staticTexts), ["硬朗"], name, line: line)
        XCTAssertEqual(labels(app.buttons), [], name, line: line)
    }
    /// Where the answers, the names and the buttons were. None of these points is on 关闭.
    private func tapOldPlaces() {
        for y in [0.4, 0.5, 0.6, 0.7, 0.8, 0.93] {
            for x in [0.3, 0.7] { app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap() }
        }
    }
    private func bothAnswersStand(_ move: String, _ name: String, line: UInt = #line) {
        press("关闭", line: line)
        openSheet(line: line)
        XCTAssertTrue(app.buttons["✓ 喜欢"].exists, name, line: line)
        XCTAssertEqual(pickMove(line: line), move, line: line)
        XCTAssertTrue(app.buttons["✓ 疼了"].exists, name, line: line)
        press("关闭", line: line)
        openSheet(line: line)
    }

    func testTheWholeWorkoutAndAMovementStayApart() {
        let move = recordBoth()
        go(to: .showing)
        XCTAssertEqual(shown.label, "喜欢")
        XCTAssertFalse(text(move).exists)
        XCTAssertFalse(text("疼了").exists)
        capture("shown")
        button("收起来").tap()
        onlyThePutAwayPage("shown")
        capture("put-away")
        press("关闭")
        openSheet()
        rate("太难了")
        pickMove()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        XCTAssertFalse(button("给身边人看").exists)
        button("删除这条反馈").tap()
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        press("关闭")
        openSheet()
        XCTAssertTrue(app.buttons["✓ 太难了"].exists)
        button("删除这条反馈").tap()
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        XCTAssertFalse(button("给身边人看").exists)
    }

    /// Notification Center over the sheet: the app turns inactive and never goes to the background.
    private func inactive(from start: Start) {
        let move = recordBoth()
        go(to: start)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.002))
            .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.8)))
        Thread.sleep(forTimeInterval: 1)
        capture("inactive-\(start)")
        nothingUnderTheCover("\(start)")
        XCTAssertEqual(app.state, .runningForeground)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.995))
            .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        XCTAssertTrue(cover.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)
        onlyThePutAwayPage("\(start)")
        capture("inactive-\(start)-back")
        tapOldPlaces()
        onlyThePutAwayPage("\(start)")
        bothAnswersStand(move, "\(start)")
    }
    func testInactiveWhileEditing() { inactive(from: .editing) }
    func testInactiveWhileShowing() { inactive(from: .showing) }
    func testInactiveWhileChoosing() { inactive(from: .choosing) }

    private func home(from start: Start) {
        let move = recordBoth()
        go(to: start)
        XCUIDevice.shared.press(.home)
        let away = NSPredicate { [app] _, _ in [.runningBackground, .runningBackgroundSuspended].contains(app!.state) }
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: away, object: nil)], timeout: 8), .completed)
        Thread.sleep(forTimeInterval: 1.5)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.998))
            .press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)),
                   withVelocity: .slow, thenHoldForDuration: 1)
        Thread.sleep(forTimeInterval: 1.5)
        capture("card-\(start)")
        app.activate()
        onlyThePutAwayPage("\(start)")
        tapOldPlaces()
        onlyThePutAwayPage("\(start)")
        bothAnswersStand(move, "\(start)")
    }
    func testHomeWhileEditing() { home(from: .editing) }
    func testHomeWhileShowing() { home(from: .showing) }
    func testHomeWhileChoosing() { home(from: .choosing) }

    /// A shaky hand: the second tap of a pair must not undo what the first one did.
    private func secondTaps(after seconds: TimeInterval) throws {
        func twice(_ element: XCUIElement, _ seconds: TimeInterval) throws {
            let frame = element.frame
            try TwoTaps.tap(at: CGPoint(x: frame.midX, y: frame.midY), again: seconds)
            Thread.sleep(forTimeInterval: seconds + 1.5)
        }
        let move = recordBoth()
        // The name just picked is replaced by the page of answers.
        openChoices()
        try twice(firstMove, seconds)
        XCTAssertTrue(text(move + "怎么样").exists)
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        // The list takes the place of the button that opened it.
        try twice(button("选择动作或整次练习"), seconds)
        XCTAssertTrue(button("取消").exists)
        button("取消").tap()
        XCTAssertTrue(text(move + "怎么样").waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1.2)
        press("关闭")
        openSheet()
        go(to: .showing)
        Thread.sleep(forTimeInterval: 0.6)
        try twice(button("收起来"), seconds)
        onlyThePutAwayPage("twice \(seconds)")
        try twice(button("关闭"), seconds)
        XCTAssertTrue(button("说说感受").exists)
        XCTAssertFalse(text("怎么样").exists, "opened again")
        XCTAssertFalse(app.staticTexts["feedbackPutAway"].exists)
        openSheet()
        XCTAssertTrue(app.buttons["✓ 喜欢"].exists)
    }
    func testAQuickSecondTapIsHarmless() throws { try secondTaps(after: 0.3) }
    func testALateSecondTapIsHarmless() throws { try secondTaps(after: 0.8) }
}
