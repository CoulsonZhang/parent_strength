import XCTest

/// What Round 55 left unchecked about the elder's own feedback: the app switcher over the page that is held up,
/// the text sizes between normal and largest, and that no word speaks of telling the family. Every launch is muted.
final class Round57UITests: XCTestCase {
    private var app: XCUIApplication!
    private let ratings = ["太难了", "太轻松", "疼了", "喜欢"]

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }
    private var shown: XCUIElement { app.staticTexts["shownFeeling"].firstMatch }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.4)
        button(name).tap()
    }
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Round57-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func openFeedback(size: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES", "-demo", "checkin"]
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
        for name in ["正好", "下一步", "没有", "全都做了", "好了"] { press(name) }
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
    }
    private func rate(_ name: String, line: UInt = #line) {
        let one = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch
        let area = app.scrollViews.firstMatch.frame
        func inside() -> Bool { one.isHittable && area.contains(CGPoint(x: one.frame.midX, y: one.frame.midY)) }
        for _ in 0..<8 where !inside() { app.swipeUp(velocity: .slow) }
        for _ in 0..<8 where !inside() { app.swipeDown(velocity: .slow) }
        XCTAssertTrue(inside(), name, line: line)
        one.tap()
        XCTAssertTrue(app.buttons["✓ " + name].waitForExistence(timeout: 3), name, line: line)
    }
    private func pickMove() {
        for _ in 0..<6 where !button("选择动作或整次练习").isHittable { app.swipeDown() }
        button("选择动作或整次练习").tap()
        XCTAssertTrue(button("整次练习").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
        app.scrollViews.firstMatch.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(text("单个动作的感受只存在这台手机上").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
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

    /// Nobody was agreed to for pain here, so every state of the sheet stays silent about telling anybody.
    func testNothingSpeaksOfTellingTheFamily() {
        openFeedback()
        let claims = ["告诉", "发送", "已发", "通知", "发不出去", "同意", "张敏"]
        let secret = NSCompoundPredicate(orPredicateWithSubpredicates: claims.map { NSPredicate(format: "label CONTAINS %@", $0) })
        func silent(line: UInt = #line) {
            let found = app.descendants(matching: .any).matching(secret)
            XCTAssertEqual(found.count, 0, found.firstMatch.exists ? found.firstMatch.label : "", line: line)
            XCTAssertEqual(app.switches.count, 0, line: line)
        }
        XCTAssertTrue(text("感受只存在这台手机上，不会发给家里人").exists)
        silent()
        for name in ratings { rate(name); silent() }
        rate("疼了")
        silent()
        press("给身边人看")
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        silent()
        // Nor does it promise to put itself away.
        XCTAssertFalse(text("锁屏").exists)
        XCTAssertFalse(text("别的 App").exists)
        press("收起来")
        putAway()
        silent()
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        silent()
        press("删除这条反馈")
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        silent()
        pickMove()
        rate("疼了")
        silent()
        // Deleted stays deleted, and the movement keeps its own answer.
        press("关闭")
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        for name in ratings { XCTAssertFalse(app.buttons["✓ " + name].exists, name) }
        XCTAssertFalse(button("给身边人看").exists)
        pickMove()
        XCTAssertTrue(app.buttons["✓ 疼了"].waitForExistence(timeout: 3))
    }

    /// The page held up for someone in the room is covered in the app switcher, and gone after leaving the app.
    func testShownPageIsCoveredInTheSwitcher() {
        openFeedback()
        rate("疼了")
        press("给身边人看")
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.4)
        let cover = app.descendants(matching: .any)["feedbackCover"].firstMatch
        XCTAssertFalse(cover.exists)
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        screen.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.998))
            .press(forDuration: 0.05, thenDragTo: screen.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)),
                   withVelocity: .slow, thenHoldForDuration: 1)
        Thread.sleep(forTimeInterval: 1.5)
        capture("shown-switcher")
        XCTAssertTrue(cover.exists)
        app.activate()
        XCTAssertTrue(cover.waitForNonExistence(timeout: 5))
        putAway()
        reenter()
        press("给身边人看")
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5)
        XCUIDevice.shared.press(.home)
        let away = NSPredicate { [app] _, _ in [.runningBackground, .runningBackgroundSuspended].contains(app!.state) }
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: away, object: nil)], timeout: 8), .completed)
        app.activate()
        putAway()
        capture("shown-back")
    }

    /// Every answer can be reached and recorded, and the page can be held up and put away.
    private func works(at size: String, _ name: String) {
        openFeedback(size: size)
        capture(name + "-top")
        for rating in ratings { rate(rating) }
        rate("疼了")
        capture(name + "-answered")
        let show = button("给身边人看")
        for _ in 0..<6 where !show.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(show.isHittable)
        XCTAssertTrue(button("关闭").isHittable)
        press("给身边人看")
        XCTAssertTrue(shown.waitForExistence(timeout: 5))
        XCTAssertEqual(shown.label, "疼了")
        Thread.sleep(forTimeInterval: 1.4)
        capture(name + "-shown")
        XCTAssertTrue(button("收起来").isHittable)
        app.swipeUp()
        capture(name + "-shown-end")
        press("收起来")
        putAway()
        capture(name + "-put-away")
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        let delete = button("删除这条反馈")
        for _ in 0..<6 where !delete.isHittable { app.swipeUp(velocity: .slow) }
        delete.tap()
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
    }
    func testLargestOrdinaryText() { works(at: "UICTContentSizeCategoryXXXL", "xxxl") }
    func testFirstAccessibilitySize() { works(at: "UICTContentSizeCategoryAccessibilityM", "ax1") }
    func testMiddleAccessibilitySize() { works(at: "UICTContentSizeCategoryAccessibilityXL", "ax3") }
    func testLargestAccessibilitySize() { works(at: "UICTContentSizeCategoryAccessibilityXXXL", "ax5") }
}
