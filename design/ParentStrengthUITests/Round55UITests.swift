import XCTest

/// The elder's own feedback, held up on their own phone. Every launch is muted.
final class Round55UITests: XCTestCase {
    private var app: XCUIApplication!
    private let largest = "UICTContentSizeCategoryAccessibilityXXXL"
    private let ratings = ["太难了", "太轻松", "疼了", "喜欢"]

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func launch(_ arguments: [String], size: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES"] + arguments
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
    }
    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.4)
        button(name).tap()
    }
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Round55-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func openFeedback(_ arguments: [String] = [], size: String? = nil) {
        launch(["-demo", "checkin"] + arguments, size: size)
        for name in ["正好", "下一步", "没有", "全都做了", "好了"] { press(name) }
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
    }
    private func rating(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch
    }
    private func rate(_ name: String, line: UInt = #line) {
        for _ in 0..<6 where !rating(name).isHittable { app.swipeUp() }
        // A sliver above the pinned button counts as hittable. Bring the middle into view.
        let area = app.scrollViews.firstMatch.frame
        for _ in 0..<4 where !area.contains(CGPoint(x: rating(name).frame.midX, y: rating(name).frame.midY)) { app.swipeUp(velocity: .slow) }
        rating(name).tap()
        XCTAssertTrue(app.buttons["✓ " + name].waitForExistence(timeout: 3), name, line: line)
    }
    /// Put away: the title, the way back and one button. Nothing about the workout.
    private func putAway(line: UInt = #line) {
        XCTAssertTrue(app.staticTexts["feedbackPutAway"].waitForExistence(timeout: 5), line: line)
        XCTAssertFalse(app.staticTexts["shownFeeling"].exists, line: line)
        // XCUITest also lists the page under the sheet, which has these two.
        XCTAssertEqual(app.buttons.allElementsBoundByIndex.map(\.label).filter { !["好的", "说说感受"].contains($0) }, ["关闭"], line: line)
        XCTAssertTrue(button("关闭").isHittable, line: line)
    }
    private func reenter(line: UInt = #line) {
        press("关闭", line: line)
        press("说说感受", line: line)
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5), line: line)
        Thread.sleep(forTimeInterval: 1.2)
    }

    func testEverythingFitsWithoutScrolling() {
        openFeedback()
        rate("疼了")
        let screen = app.windows.firstMatch.frame
        for element in ratings.map(rating) + [button("给身边人看"), button("删除这条反馈"), button("关闭")] {
            XCTAssertTrue(element.exists)
            XCTAssertTrue(screen.contains(element.frame), "\(element.label) \(element.frame) \(screen)")
        }
        // Two rows of two.
        XCTAssertEqual(rating("太难了").frame.minY, rating("太轻松").frame.minY)
        XCTAssertEqual(rating("疼了").frame.minY, rating("喜欢").frame.minY)
        XCTAssertGreaterThan(rating("疼了").frame.minY, rating("太难了").frame.maxY)
        capture("answered")
    }

    func testShowsOnlyThisWorkoutAndPutsItselfAway() {
        openFeedback()
        XCTAssertFalse(button("给身边人看").exists)
        rate("疼了")
        press("给身边人看")
        let shown = app.staticTexts["shownFeeling"].firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        XCTAssertEqual(shown.label, "疼了")
        for name in ["太难了", "太轻松", "喜欢"] { XCTAssertFalse(rating(name).exists, name) }
        capture("shown")
        // It can be put away the moment it shows.
        button("收起来").tap()
        putAway()
        capture("put-away")
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        press("给身边人看")
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        app.activate()
        putAway()
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        // Changed, then deleted.
        rate("喜欢")
        press("删除这条反馈")
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        XCTAssertFalse(button("给身边人看").exists)
    }

    func testAMovementIsNotShown() {
        openFeedback()
        XCTAssertTrue(text("不会发给家里人").exists)
        press("选择动作或整次练习")
        XCTAssertTrue(button("整次练习").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
        let item = app.scrollViews.firstMatch.buttons.element(boundBy: 1)
        let name = item.label
        item.tap()
        XCTAssertTrue(text(name + "怎么样").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(text("单个动作的感受只存在这台手机上").waitForExistence(timeout: 5))
        rate("疼了")
        XCTAssertFalse(button("给身边人看").exists)
    }

    func testLargestText() {
        openFeedback(size: largest)
        rate("疼了")
        XCTAssertTrue(button("给身边人看").isHittable)
        XCTAssertTrue(button("关闭").isHittable)
        capture("ax5-answered")
        press("给身边人看")
        XCTAssertTrue(app.staticTexts["shownFeeling"].waitForExistence(timeout: 5))
        XCTAssertTrue(button("收起来").isHittable)
        capture("ax5-shown")
        XCTAssertEqual(app.staticTexts["shownFeeling"].label, "疼了")
        press("收起来")
        putAway()
        capture("ax5-put-away")
        // Wherever the page is scrolled to, the pinned button is the one that is pressed.
        for _ in 0..<3 {
            reenter()
            app.swipeUp(velocity: .slow)
            press("给身边人看")
            XCTAssertTrue(app.staticTexts["shownFeeling"].waitForExistence(timeout: 5))
            XCTAssertEqual(app.staticTexts["shownFeeling"].label, "疼了")
            press("收起来")
            putAway()
        }
    }
}
