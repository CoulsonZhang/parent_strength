import XCTest

/// The internal page and its shortcuts, with real taps, and proof that a formal Release build has none of it.
/// Every launch is muted, and no test presses 拨打 120.
final class Round85UITests: XCTestCase {
    private var app: XCUIApplication!
    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func open(_ demo: String, on: Bool = true, _ more: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES", "-demo", demo] + (on ? ["-internalShortcuts", "YES"] : []) + more
        app.launch()
    }
    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.3)
        button(name).tap()
    }
    private func shortcut(_ name: String, line: UInt = #line) {
        press("internalMenu", line: line)
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), name, line: line)
        Thread.sleep(forTimeInterval: 0.6)
        if !row.isHittable { app.swipeUp() }
        row.tap()
    }
    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "Round85-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private var tools: [XCUIElement] {
        ["internalMenu", "internalNext", "internalSwitch", "internalVersion"].map { app.descendants(matching: .any)[$0].firstMatch }
    }

    /// Off until switched on, and only seven quick taps lead to the switch.
    func testSevenTapsOnTheVersionOpenThePage() {
        open("settings", on: false)
        let version = app.staticTexts["internalVersion"]
        XCTAssertTrue(version.waitForExistence(timeout: 10))
        XCTAssertFalse(button("internalMenu").exists)
        Thread.sleep(forTimeInterval: 1)
        app.swipeUp()
        capture("settings")
        for _ in 0..<6 { version.tap() }
        Thread.sleep(forTimeInterval: 2)
        XCTAssertFalse(app.switches["internalSwitch"].exists)
        for _ in 0..<7 { version.tap() }
        XCTAssertTrue(app.switches["internalSwitch"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6)
        capture("internal-page")
    }

    func testShortcutsWhileTraining() {
        open("workout", "-demoAt", "300")
        XCTAssertTrue(button("internalNext").waitForExistence(timeout: 10))
        capture("training")
        press("internalNext")
        press("internalMenu")
        Thread.sleep(forTimeInterval: 0.8)
        capture("menu")
        press("取消")
        shortcut("直接到练后三问")
        XCTAssertTrue(button("正好").waitForExistence(timeout: 10))
        XCTAssertFalse(button("internalNext").exists)
    }

    func testStraightToTheFeedbackAndReset() {
        open("home")
        XCTAssertTrue(button("start").waitForExistence(timeout: 10))
        shortcut("直接到练完页")
        press("说说感受")
        XCTAssertTrue(button("喜欢").waitForExistence(timeout: 5))
        XCTAssertFalse(button("internalMenu").isHittable, "the sheet is above the button")
        press("关闭")
        shortcut("回首页")
        XCTAssertTrue(button("start").waitForExistence(timeout: 5))
        reset()
    }
    /// Asks first.
    private func reset() {
        shortcut("重置今日记录")
        let sure = app.buttons.matching(NSPredicate(format: "label == %@", "重置今日记录")).firstMatch
        XCTAssertTrue(sure.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.8)
        capture("reset")
        sure.tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(button("start").waitForExistence(timeout: 5))
    }

    func testChangingWhoseThePhoneIs() {
        open("home")
        shortcut("换成家人的手机")
        shortcut("换成长辈的手机")
        XCTAssertTrue(button("start").waitForExistence(timeout: 10))
    }

    /// Not there on 32 and 33, by either way in, and back afterwards.
    func testNothingOnTheEmergencyPages() {
        open("paused", "-demoAt", "300")
        XCTAssertTrue(button("internalMenu").waitForExistence(timeout: 10))
        XCTAssertFalse(button("internalMenu").frame.intersects(button("身体不舒服").frame))
        press("身体不舒服")
        XCTAssertTrue(button("拨打 120").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertFalse(button("internalMenu").exists)
        XCTAssertFalse(button("internalNext").exists)
        capture("emergency")
        press("不练了，歇着")
        XCTAssertTrue(button("还是不舒服").waitForExistence(timeout: 5))
        XCTAssertFalse(button("internalMenu").exists)
        press("还是不舒服")
        XCTAssertTrue(button("拨打 120").waitForExistence(timeout: 5))
        XCTAssertFalse(button("internalMenu").exists)
        press("知道了")
        XCTAssertTrue(button("start").waitForExistence(timeout: 5))
        XCTAssertTrue(button("internalMenu").waitForExistence(timeout: 5))
    }

    func testNothingOnTheEmergencyPageAfterTraining() {
        open("checkin")
        for name in ["正好", "下一步", "有", "胸口痛\n喘不上气", "下一步"] { press(name) }
        XCTAssertTrue(button("拨打 120").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertFalse(button("internalMenu").exists)
    }

    // MARK: A Release build in place of the app under test. TEST_RUNNER_RELEASE_APP=formal or internal, on a throwaway simulator.

    func testReleaseBuild() throws {
        let kind = ProcessInfo.processInfo.environment["RELEASE_APP"] ?? ""
        try XCTSkipUnless(["formal", "internal"].contains(kind), "Needs a Release app")
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES"]
        app.launch()
        if button("开始").waitForExistence(timeout: 8) { for name in ["开始", "就选这位", "先不听"] { press(name) } }
        XCTAssertTrue(button("start").waitForExistence(timeout: 10))
        if kind == "internal" {
            XCTAssertFalse(button("internalMenu").exists, "off until switched on")
            press("设置")
            let version = app.staticTexts["internalVersion"]
            XCTAssertTrue(version.waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 1)
            app.swipeUp()
            for _ in 0..<7 { version.tap() }
            let toggle = app.switches["internalSwitch"]
            XCTAssertTrue(toggle.waitForExistence(timeout: 5))
            toggle.switches.firstMatch.exists ? toggle.switches.firstMatch.tap() : toggle.tap()
            press("完成")
            XCTAssertTrue(button("internalMenu").waitForExistence(timeout: 5))
            capture("release-internal")
            // The demo's today is fixed, so what counts as today is checked here, with the real store.
            press("返回")
            shortcut("直接到练完页")
            XCTAssertTrue(button("说说感受").waitForExistence(timeout: 10))
            shortcut("回首页")
            XCTAssertTrue(app.staticTexts["今天练过了"].waitForExistence(timeout: 5))
            reset()
            XCTAssertFalse(app.staticTexts["今天练过了"].exists)
            // Stays on in the stored settings, so the formal build that is installed over this one meets an old switch that is on.
            app.terminate(); app.launch()
            XCTAssertTrue(button("internalMenu").waitForExistence(timeout: 10))
            return
        }
        // The old switch may be on in the stored settings, and here it is on by launch argument as well.
        for arguments in [[], ["-internalShortcuts", "YES"]] {
            app.terminate()
            app.launchArguments = ["-mute", "YES", "-reminderAsked", "YES"] + arguments
            app.launch()
            XCTAssertTrue(button("start").waitForExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 1.5)
            XCTAssertEqual(tools.filter(\.exists).count, 0)
            press("设置")
            XCTAssertTrue(button("返回").waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: 1.2)
            XCTAssertEqual(tools.filter(\.exists).count, 0)
            capture("release-formal-settings" + (arguments.isEmpty ? "" : "-argument"))
            app.swipeUp()
            // Where the version is in an internal build: the free space below the last row, and the bottom of the screen.
            let last = app.buttons.allElementsBoundByIndex.map(\.frame.maxY).max() ?? 0, screen = app.windows.firstMatch.frame
            for y in [last + 22, screen.maxY - 40] {
                let place = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: screen.midX, dy: y))
                for _ in 0..<8 { place.tap() }
            }
            Thread.sleep(forTimeInterval: 1)
            XCTAssertEqual(tools.filter(\.exists).count, 0)
            press("返回")
            // The way everyone starts: nothing on the preparation page or in training either.
            press("start")
            if button("还想再练一次").waitForExistence(timeout: 2) { press("还想再练一次") }
            XCTAssertEqual(tools.filter(\.exists).count, 0)
            XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "内部")).firstMatch.exists)
        }
    }
}
