import XCTest

/// REVIEW30 P1-5. A shaky second tap 0.8 seconds later must not press the button that took the first one's place.
/// Every launch is a muted demo with records in memory. The simulator cannot place calls, and no test needs one.
final class DoubleTapTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() { continueAfterFailure = false }
    override func tearDown() { app?.terminate() }

    private func open(_ options: String...) {
        app = XCUIApplication()
        app.launchArguments = ["-mute", "YES", "-reminderAsked", "NO", "-demo"] + options
        app.launch()
    }

    private func button(_ name: String) -> XCUIElement { app.buttons[name].firstMatch }

    private func press(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, file: file, line: line)
        Thread.sleep(forTimeInterval: 1.3) // the page's own guard
        button(name).tap()
    }

    private func pressTwice(_ name: String, after seconds: TimeInterval = 0.8, file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(button(name).waitForExistence(timeout: 10), name, file: file, line: line)
        Thread.sleep(forTimeInterval: 1.3)
        let frame = button(name).frame
        try TwoTaps.tap(at: CGPoint(x: frame.midX, y: frame.midY), again: seconds)
        Thread.sleep(forTimeInterval: seconds + 1.5) // the events may still be playing when the call returns
    }

    func testUnwellReportIsNotCancelled() throws {
        open("workout", "-demoAt", "311")
        press("暂停")
        try pressTwice("身体不舒服")
        XCTAssertTrue(button("点错了，回去").exists)
        XCTAssertTrue(button("拨打 120").exists)
    }

    /// The same two taps further apart do go back. Without this, the test above could pass because no tap arrived.
    func testALaterSecondTapWorks() throws {
        open("workout", "-demoAt", "311")
        press("暂停")
        try pressTwice("身体不舒服", after: 2)
        XCTAssertFalse(button("点错了，回去").exists)
        XCTAssertTrue(button("接着练").exists)
    }

    func testStoppingDoesNotCall() throws {
        open("workout", "-demoAt", "311")
        press("暂停")
        press("身体不舒服")
        try pressTwice("不练了，歇着")
        XCTAssertTrue(button("好的").exists)
        XCTAssertTrue(button("拨打 120").exists)
        XCTAssertFalse(app.alerts.firstMatch.exists, "the call button was pressed")
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testDiscomfortQuestionIsNotAnsweredUnread() throws {
        open("checkin")
        press("正好")
        try pressTwice("下一步")
        XCTAssertTrue(button("有").exists)
        XCTAssertTrue(button("没有").exists)
    }

    func testReminderIsNotAcceptedUnread() throws {
        open("completed")
        try pressTwice("好的")
        XCTAssertTrue(button("就这样").exists)
        XCTAssertFalse(button("就这样").isEnabled, "nothing is chosen in advance")
    }

    /// Half a second, as on every other page: "暂停" twice must not press "身体不舒服".
    func testPauseIsNotReportedAsUnwell() throws {
        open("workout", "-demoAt", "311")
        try pressTwice("暂停", after: 0.4)
        XCTAssertTrue(button("接着练").exists)
        XCTAssertFalse(button("点错了，回去").exists)
    }
}
