import XCTest

/// Feedback after a workout, the library on page 72 and the silent tips, with real taps. Every launch is muted, and no test presses 拨打 120.
final class Round46UITests: XCTestCase {
    private var app: XCUIApplication!
    private let largest = "UICTContentSizeCategoryAccessibilityXXXL"

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func launch(_ arguments: [String], size: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES"] + arguments
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
    }
    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.4)
        button(name).tap()
    }
    private func capture(_ name: String) {
        // The whole screen: an app screenshot of the 375x667 window on an iPad is cropped.
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Round46-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func text(_ part: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch
    }
    private func reach(_ element: XCUIElement, line: UInt = #line) {
        for _ in 0..<6 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, line: line)
    }
    /// All four answers are on the screen as the sheet opens, without scrolling.
    private func answersFit(line: UInt = #line) {
        let screen = app.windows.firstMatch.frame
        for name in ["太难了", "太轻松", "疼了", "喜欢"] {
            let frame = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch.frame
            XCTAssertGreaterThan(frame.height, 0, name, line: line)
            XCTAssertTrue(screen.contains(frame), "\(name) \(frame) \(screen)", line: line)
        }
    }
    private func finishCheckIn() {
        for name in ["正好", "下一步", "没有", "全都做了", "好了"] { press(name) }
        XCTAssertTrue(button("说说感受").waitForExistence(timeout: 10))
    }
    private func rate(_ name: String, line: UInt = #line) {
        let one = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch
        reach(one, line: line)
        one.tap()
        XCTAssertTrue(app.buttons["✓ " + name].waitForExistence(timeout: 3), name, line: line)
    }
    /// Returns the name of the movement picked.
    private func pickMove() -> String {
        for _ in 0..<6 where !button("选择动作或整次练习").isHittable { app.swipeDown() }
        button("选择动作或整次练习").tap()
        let items = app.collectionViews.buttons
        XCTAssertTrue(items.element(boundBy: 1).waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        capture("feedback-scope")
        let name = items.element(boundBy: 1).label
        items.element(boundBy: 1).tap()
        XCTAssertTrue(text(name + "怎么样").waitForExistence(timeout: 5))
        return name
    }
    private func feedback() -> String {
        capture("completion")
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        XCTAssertTrue(text("回答只保存在这台手机上，家里人查看的功能还没开放").exists)
        XCTAssertFalse(text("动作库").exists)
        capture("feedback-empty")
        rate("喜欢")
        rate("太难了")
        XCTAssertFalse(app.buttons["✓ 喜欢"].exists)
        let move = pickMove()
        XCTAssertFalse(app.buttons["✓ 太难了"].exists)
        rate("疼了")
        // Pain is a category: nothing asks where, how or for words.
        XCTAssertEqual(app.textFields.count + app.textViews.count + app.alerts.count, 0)
        capture("feedback-move-pain")
        return move
    }

    func testWholeWorkoutAndOneMovement() {
        launch(["-demo", "checkin"])
        finishCheckIn()
        _ = feedback()
        press("关闭")
        press("说说感受")
        XCTAssertTrue(app.buttons["✓ 太难了"].waitForExistence(timeout: 5))
        capture("feedback-reopened")
        reach(button("删除这条反馈"))
        button("删除这条反馈").tap()
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        _ = pickMove()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)
        press("关闭")
        press("好的")
        XCTAssertTrue(button("日历").waitForExistence(timeout: 8))
    }

    /// The four answers stay where they are, so a quick second tap lands on the button that was seen.
    func testAnswersDoNotMove() {
        launch(["-demo", "checkin"])
        finishCheckIn()
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let names = ["太难了", "太轻松", "疼了", "喜欢"]
        func tops() -> [CGFloat] {
            names.map { app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", $0)).firstMatch.frame.minY }
        }
        let before = tops()
        answersFit()
        for name in names { rate(name); XCTAssertEqual(tops(), before, name) }
        answersFit()
        capture("feedback-answered")
        XCTAssertTrue(button("删除这条反馈").exists)
        reach(button("删除这条反馈"))
        let scrolled = tops()
        button("删除这条反馈").tap()
        XCTAssertTrue(text("已删除").waitForExistence(timeout: 3))
        XCTAssertFalse(button("删除这条反馈").exists)
        XCTAssertEqual(tops(), scrolled)
    }

    func testFeedbackCanBeSkipped() {
        launch(["-demo", "checkin"])
        finishCheckIn()
        XCTAssertTrue(button("好的").isHittable)
        press("好的")
        XCTAssertTrue(button("日历").waitForExistence(timeout: 8))
    }

    func testLargestTextFeedback() {
        launch(["-demo", "checkin"], size: largest)
        finishCheckIn()
        capture("completion-ax5")
        XCTAssertTrue(button("好的").isHittable)
        press("说说感受")
        Thread.sleep(forTimeInterval: 1)
        capture("feedback-ax5-top")
        for name in ["太难了", "太轻松", "疼了", "喜欢"] { rate(name) }
        capture("feedback-ax5-bottom")
        press("关闭")
        press("好的")
        XCTAssertTrue(button("日历").waitForExistence(timeout: 8))
    }

    func testEmptyFamilyLibrary() {
        launch(["-demo", "familyEmpty"])
        XCTAssertTrue(button("动作库").waitForExistence(timeout: 10))
        let names = ["动作库", "添加家里人", "家里人给了我数字", "选错了？我是长辈"]
        for name in names { XCTAssertTrue(button(name).isHittable, name) }
        for (i, a) in names.enumerated() {
            for b in names.dropFirst(i + 1) { XCTAssertFalse(button(a).frame.intersects(button(b).frame), a + b) }
        }
        capture("page72")
        press("动作库")
        let chair = app.buttons.matching(NSPredicate(format: "label CONTAINS '椅子起立'")).firstMatch
        XCTAssertTrue(chair.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["本机反馈"].exists)
        capture("page72-guides")
        chair.tap()
        XCTAssertTrue(app.staticTexts["讲解还没有请专业人员看过。仅供了解，请按原计划练。"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        press("关闭")
        press("家里人给了我数字")
        press("返回")
        press("添加家里人")
        XCTAssertTrue(button("下一步").waitForExistence(timeout: 8))
    }

    func testEmptyFamilyLargestText() {
        launch(["-demo", "familyEmpty"], size: largest)
        XCTAssertTrue(button("动作库").waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        capture("page72-ax5")
        press("动作库")
        Thread.sleep(forTimeInterval: 1)
        capture("page72-guides-ax5")
    }

    /// What a family phone shows while there is no invitation service, as in the shipping build.
    func testNoInvitationServiceStillOpensGuides() {
        launch(["-demo", "familyEmpty", "-demoNoInvites", "1"])
        XCTAssertTrue(button("动作库").waitForExistence(timeout: 10))
        capture("no-invites")
        press("动作库")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS '椅子起立'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["本机反馈"].exists)
    }

    // MARK: Silent tips

    private func tip(at second: Int, _ words: String, _ name: String, size: String? = nil) {
        launch(["-demo", "workout", "-demoAt", String(second)], size: size)
        let badge = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        XCTAssertTrue(badge.waitForExistence(timeout: 25), words)
        capture(name)
        XCTAssertTrue(badge.waitForNonExistence(timeout: 8), words)
        capture(name + "-cleared")
    }
    func testChairTipShowsThenClears() { tip(at: 230, "脚踩稳。需要就扶住扶手", "tip-chair") }
    func testWallPushTipShowsThenClears() { tip(at: 284, "身体挺直，慢慢靠近墙", "tip-push") }
    func testTipAtLargestText() { tip(at: 284, "身体挺直，慢慢靠近墙", "tip-push-ax5", size: largest) }

    // MARK: A real workout, from home to the check-in

    private func trainBriefly(again: Bool = false) {
        press(again ? "还想练" : "start")
        if again { press("还想再练一次") }
        press("都准备好了")
        // Preparation cannot be skipped. Then the five warm-up moves are, one at a time.
        Thread.sleep(forTimeInterval: 21)
        for _ in 0..<5 {
            press("暂停")
            press("不练了")
            press("只是这个动作")
            press("接着练")
            Thread.sleep(forTimeInterval: 3.2)
        }
        // Ten seconds to get ready again, then twenty before the first set. Only a started set is recorded.
        Thread.sleep(forTimeInterval: 38)
        press("暂停")
        press("不练了")
        press("今天都不练了")
        finishCheckIn()
    }

    /// Recorded on this phone, then read back from the library's history.
    func testHistoryShowsWhatWasRecorded() {
        launch(["-demo", "familyTrains"])
        XCTAssertTrue(button("去练").waitForExistence(timeout: 10))
        reach(button("去练"))
        press("去练")
        trainBriefly()
        let move = feedback()
        press("关闭")
        press("好的")
        press("回到家里人")
        press("设置")
        let item = app.collectionViews.buttons["动作库"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        item.tap()
        press("本机反馈")
        XCTAssertTrue(app.staticTexts[move + " · 疼了"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["整次练习 · 太难了"].exists)
        capture("history")
    }

    // MARK: The real store. Opt in with TEST_RUNNER_REAL_STORE=1, only on a simulator whose app data may be thrown away.

    private func realStore() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["REAL_STORE"] == "1", "Writes to the real store")
        launch([])
        if button("开始").waitForExistence(timeout: 6) { for name in ["开始", "就选这位", "先不听"] { press(name) } }
    }
    func testRealStore1Records() throws {
        try realStore()
        trainBriefly()
        _ = feedback()
        press("关闭")
        press("好的")
        app.terminate()
        app.launch()
        XCTAssertTrue(button("日历").waitForExistence(timeout: 10))
        capture("real-relaunched")
    }
    /// The host damages the feedback file first. The workout is still saved, the sheet says so, and the next answer is saved in a new file.
    func testRealStore2DamagedFeedbackNeverBlocks() throws {
        try realStore()
        trainBriefly(again: true)
        press("说说感受")
        XCTAssertTrue(text("反馈没存好").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        capture("feedback-failed")
        answersFit()
        let like = button("喜欢")
        reach(like)
        like.tap()
        XCTAssertTrue(app.buttons["✓ 喜欢"].waitForExistence(timeout: 3))
        XCTAssertFalse(text("反馈没存好").exists)
        capture("feedback-recovered")
        press("关闭")
        press("说说感受")
        XCTAssertTrue(app.buttons["✓ 喜欢"].waitForExistence(timeout: 5))
        XCTAssertFalse(text("反馈没存好").exists)
        press("关闭")
        press("好的")
        XCTAssertTrue(button("日历").waitForExistence(timeout: 8))
    }
}
