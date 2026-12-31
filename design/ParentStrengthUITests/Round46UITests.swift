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
        // A sliver above the pinned button counts as hittable. Bring the middle into view.
        let area = app.scrollViews.firstMatch.frame
        for _ in 0..<4 where !area.contains(CGPoint(x: one.frame.midX, y: one.frame.midY)) { app.swipeUp(velocity: .slow) }
        one.tap()
        XCTAssertTrue(app.buttons["✓ " + name].waitForExistence(timeout: 3), name, line: line)
    }
    /// Returns the name of the movement picked.
    private func pickMove() -> String {
        for _ in 0..<6 where !button("选择动作或整次练习").isHittable { app.swipeDown() }
        button("选择动作或整次练习").tap()
        // The names are in the page: 关闭 in the title bar, then the whole workout, then the movements.
        XCTAssertTrue(button("整次练习").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
        capture("feedback-scope")
        let first = app.scrollViews.firstMatch.buttons.element(boundBy: 1)
        let name = first.label
        XCTAssertFalse(["整次练习", "取消"].contains(name))
        first.tap()
        XCTAssertTrue(text(name + "怎么样").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.2)
        return name
    }
    private func putAway(line: UInt = #line) {
        XCTAssertTrue(app.staticTexts["feedbackPutAway"].waitForExistence(timeout: 5), line: line)
        // XCUITest also lists the page under the sheet, which has these two.
        XCTAssertEqual(app.buttons.allElementsBoundByIndex.map(\.label).filter { !["好的", "说说感受"].contains($0) }, ["关闭"], line: line)
        XCTAssertFalse(text("怎么样").exists, line: line)
    }
    private func reenter(line: UInt = #line) {
        press("关闭", line: line)
        press("说说感受", line: line)
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5), line: line)
        Thread.sleep(forTimeInterval: 1.2)
    }
    private func feedback() -> String {
        capture("completion")
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        XCTAssertTrue(text("感受只存在这台手机上，不会发给家里人").exists)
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

    /// Every row of the open library, top to bottom: no way into past answers, and no hint that there are any.
    private func libraryShowsNoFeedback(_ name: String, line: UInt = #line) {
        let chair = app.buttons.matching(NSPredicate(format: "label CONTAINS '椅子起立'")).firstMatch
        XCTAssertTrue(chair.waitForExistence(timeout: 5), line: line)
        XCTAssertTrue(app.navigationBars["动作库"].exists, line: line)
        capture(name)
        let words = ["反馈", "感受", "太难了", "太轻松", "疼了", "喜欢", "统计", "整次练习", "隐藏"]
        let secret = NSCompoundPredicate(orPredicateWithSubpredicates: words.map { NSPredicate(format: "label CONTAINS %@", $0) })
        func check() {
            let found = app.descendants(matching: .any).matching(secret)
            XCTAssertEqual(found.count, 0, found.firstMatch.exists ? found.firstMatch.label : "", line: line)
        }
        check()
        // The guides still open. Before scrolling, or the row can come to rest under the title bar.
        chair.tap()
        XCTAssertTrue(app.staticTexts["讲解还没有请专业人员看过。仅供了解，请按原计划练。"].waitForExistence(timeout: 5), "guide", line: line)
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["动作库"].waitForExistence(timeout: 5), "back", line: line)
        for _ in 0..<5 { app.swipeUp(); check() }
        XCTAssertFalse(chair.isHittable, "did not scroll", line: line)
        press("关闭", line: line)
    }
    /// A real workout, then 太难了 for all of it and 疼了 for one movement, read back so the file is known to hold both.
    private func recordAnswers() {
        trainBriefly()
        let move = feedback()
        press("关闭")
        press("说说感受")
        XCTAssertTrue(app.buttons["✓ 太难了"].waitForExistence(timeout: 5))
        XCTAssertEqual(pickMove(), move)
        XCTAssertTrue(app.buttons["✓ 疼了"].waitForExistence(timeout: 5))
        press("关闭")
        press("好的")
        press("回到家里人")
    }
    private func openMenuLibrary() {
        press("设置")
        let item = app.collectionViews.buttons["动作库"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        item.tap()
    }

    /// Family connected, and the owner of the phone trains too: both ways into the full library.
    func testConnectedFamilyCannotReachAnswers() {
        launch(["-demo", "familyTrains"])
        XCTAssertTrue(button("去练").waitForExistence(timeout: 10))
        reach(button("去练"))
        press("去练")
        recordAnswers()
        openMenuLibrary()
        libraryShowsNoFeedback("connected-menu")
        let entry = app.buttons["动作库"].firstMatch
        reach(entry)
        press("动作库")
        libraryShowsNoFeedback("connected-list")
    }

    /// Nobody connected and no invitation service, as in the shipping build: the public guides.
    func testUnconnectedFamilyCannotReachAnswers() {
        launch(["-demo", "familyEmpty", "-demoNoInvites", "1"])
        press("设置")
        let train = app.collectionViews.buttons["我也要练"].firstMatch
        XCTAssertTrue(train.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        train.tap()
        press("就选这位")
        for _ in 0..<2 where !button("去练").waitForExistence(timeout: 4) { app.swipeUp() }
        reach(button("去练"))
        press("去练")
        recordAnswers()
        openMenuLibrary()
        libraryShowsNoFeedback("unconnected-menu")
        let entry = app.buttons["动作库"].firstMatch
        reach(entry)
        press("动作库")
        libraryShowsNoFeedback("unconnected-list")
    }

    // MARK: Leaving the app with the feedback sheet open

    private func openSwitcher() {
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        screen.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.998))
            .press(forDuration: 0.05, thenDragTo: screen.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)),
                   withVelocity: .slow, thenHoldForDuration: 1)
        Thread.sleep(forTimeInterval: 1.5)
    }
    private func leave() {
        // A press while the switcher is still closing only brings the app back.
        Thread.sleep(forTimeInterval: 1.5)
        XCUIDevice.shared.press(.home)
        let away = NSPredicate { [app] _, _ in [.runningBackground, .runningBackgroundSuspended].contains(app!.state) }
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: away, object: nil)], timeout: 8), .completed)
        Thread.sleep(forTimeInterval: 1)
    }
    func testFeedbackIsCoveredWhileAway() {
        launch(["-demo", "checkin"])
        finishCheckIn()
        press("说说感受")
        XCTAssertTrue(text("整次练习怎么样").waitForExistence(timeout: 5))
        rate("疼了")
        let cover = app.descendants(matching: .any)["feedbackCover"].firstMatch
        XCTAssertFalse(cover.exists)
        capture("cover-before")

        // The app switcher straight from the sheet: the app is inactive and still drawing.
        openSwitcher()
        capture("cover-inactive")
        XCTAssertTrue(cover.exists)
        app.activate()
        XCTAssertTrue(cover.waitForNonExistence(timeout: 5))
        putAway()
        capture("cover-put-away")
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].exists)

        // Home first, so the card in the switcher is the picture the system kept.
        leave()
        openSwitcher()
        capture("cover-background")
        app.activate()
        XCTAssertTrue(cover.waitForNonExistence(timeout: 5))
        putAway()
        capture("cover-back")
        reenter()
        XCTAssertTrue(app.buttons["✓ 疼了"].isHittable)
        // Still usable, and once closed it stays closed.
        rate("喜欢")
        press("关闭")
        XCTAssertTrue(text("整次练习怎么样").waitForNonExistence(timeout: 5))
        leave()
        app.activate()
        XCTAssertTrue(button("说说感受").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(text("整次练习怎么样").exists)
        XCTAssertFalse(cover.exists)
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
