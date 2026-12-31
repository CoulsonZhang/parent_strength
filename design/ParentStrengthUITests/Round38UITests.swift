import XCTest

/// The new opening and the large-text pages, with real taps. Every launch is a muted demo, and no test presses 拨打 120.
final class Round38UITests: XCTestCase {
    private var app: XCUIApplication!
    private let largest = "UICTContentSizeCategoryAccessibilityXXXL"

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func open(_ demo: String, size: String? = nil, _ more: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "NO", "-demo", demo] + more
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
        app.launch()
    }
    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }
    private func press(_ name: String, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, line: line)
        Thread.sleep(forTimeInterval: 1.4)
        button(name).tap()
    }
    /// There, inside the screen, able to take a tap, and only one of each for VoiceOver.
    private func ready(_ names: String..., line: UInt = #line) {
        XCTAssertTrue(button(names[0]).waitForExistence(timeout: 8), names[0], line: line)
        Thread.sleep(forTimeInterval: 1.4)
        let screen = app.windows.firstMatch.frame
        for name in names {
            XCTAssertTrue(button(name).isHittable, name, line: line)
            XCTAssertTrue(screen.contains(button(name).frame), "\(name) \(button(name).frame)", line: line)
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", name, name)).count, 1, name, line: line)
        }
    }

    func testOpeningAsksForNoRoleAndCanSkipTheVoice() {
        open("setup", size: nil, "-demoNoInvites", "1")
        ready("开始")
        press("开始")
        ready("就选这位")
        XCTAssertFalse(button("我是长辈").exists)
        press("就选这位")
        ready("听一听", "先不听", "返回")
        press("先不听")
        XCTAssertTrue(button("start").waitForExistence(timeout: 10))
    }

    func testOpeningWithTheSample() {
        open("setup", size: nil, "-demoNoInvites", "1")
        for name in ["开始", "就选这位", "听一听"] { press(name) }
        ready("听清楚了", "声音太小", "返回")
        press("声音太小")
        ready("再听一遍", "返回")
        press("再听一遍")
        ready("听清楚了")
        press("返回")
        ready("听一听")
        press("听一听")
        press("听清楚了")
        XCTAssertTrue(button("start").waitForExistence(timeout: 10))
    }

    func testSettingsHasNoRoleRow() {
        open("settings")
        XCTAssertTrue(button("返回").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "identifier CONTAINS '这部手机' OR label CONTAINS '这部手机'")).firstMatch.exists)
    }

    func testLargestTextOnTheSafetyPages() {
        open("unwellCheck", size: largest)
        ready("拨打 120", "不练了，歇着", "点错了，回去")
        // The line that says to call must be whole without scrolling.
        let words = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '就按红按钮'")).firstMatch
        XCTAssertLessThanOrEqual(words.frame.maxY, button("拨打 120").frame.minY)
        XCTAssertFalse(app.scrollViews.firstMatch.exists)
        press("不练了，歇着")
        ready("还是不舒服", "好的")
    }

    func testLargestTextOnTheQuestionAndWhatFollows() {
        let chest = "胸口痛\n喘不上气"
        open("checkin", size: largest)
        for name in ["正好", "下一步", "有"] { press(name) }
        ready(chest, "头晕", "下一步")
        XCTAssertFalse(button("下一步").isEnabled)
        press(chest)
        XCTAssertTrue(button(chest).isSelected)
        press("下一步")
        ready("拨打 120", "知道了", "点错了，回去")
        press("点错了，回去")
        press(chest) // the answers were kept, so take this one back
        press("头晕")
        press("下一步")
        ready("还是不舒服", "知道了")
    }

    func testLargestTextReachesTheLastAnswer() {
        open("checkin", size: largest)
        for name in ["正好", "下一步", "有"] { press(name) }
        let last = button("其他地方")
        XCTAssertTrue(last.waitForExistence(timeout: 5))
        for _ in 0..<6 where !last.isHittable { app.swipeUp() }
        XCTAssertTrue(last.isHittable)
        last.tap()
        XCTAssertTrue(last.isSelected)
        XCTAssertTrue(button("下一步").isEnabled)
    }
}
